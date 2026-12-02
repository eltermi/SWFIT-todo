import Foundation
import XCTest
@testable import Sources

final class AppTests: XCTestCase {
    func testTodoDescriptionReflectsCompletion() {
        var todo = Todo(title: "Read a chapter")
        XCTAssertEqual(todo.description, "❌ Read a chapter")
        todo.isCompleted = true
        XCTAssertEqual(todo.description, "✅ Read a chapter")
    }

    func testManagerPersistsEachChangeToMemory() throws {
        let cache = InMemoryCache()
        XCTAssertNil(cache.load())
        let manager = TodosManager(cache: cache)
        manager.addTodo(with: "  Read  ")
        manager.addTodo(with: "Write")
        let restored = TodosManager(cache: cache)
        XCTAssertEqual(restored.todos.map(\.title), ["Read", "Write"])
        let id = restored.todos[1].id
        restored.toggleCompletion(forTodoAtIndex: 1)
        XCTAssertEqual(cache.load()?.last?.isCompleted, true)
        restored.toggleCompletion(forTodoAtIndex: 1)
        XCTAssertEqual(cache.load()?.last?.isCompleted, false)
        restored.deleteTodo(atIndex: 0)
        XCTAssertEqual(cache.load()?.map(\.id), [id])
        restored.deleteTodo(atIndex: 0)
        XCTAssertEqual(cache.load()?.count, 0)
    }

    func testInvalidInputPreservesTasks() {
        let cache = InMemoryCache()
        let manager = TodosManager(cache: cache)
        manager.addTodo(with: " ")
        XCTAssertNil(cache.load())
        manager.addTodo(with: "Keep")
        manager.toggleCompletion(forTodoAtIndex: -1)
        manager.deleteTodo(atIndex: 1)
        XCTAssertEqual(manager.todos.map(\.description), ["❌ Keep"])
    }

    func testFileCacheRestoresTasksInANewManager() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("todos.json")
        let first = FileSystemCache(fileURL: file)
        XCTAssertNil(first.load())
        let manager = TodosManager(cache: first)
        manager.addTodo(with: "Read")
        manager.toggleCompletion(forTodoAtIndex: 0)
        let restored = TodosManager(cache: FileSystemCache(fileURL: file))
        let todo = try XCTUnwrap(restored.todos.first)
        XCTAssertEqual(todo.id, manager.todos.first?.id)
        XCTAssertEqual(todo.title, "Read")
        XCTAssertTrue(todo.isCompleted)
        restored.deleteTodo(atIndex: 0)
        XCTAssertEqual(first.load()?.count, 0)
    }

    func testUnreadableJSONIsPreserved() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let original = Data("invalid JSON".utf8)
        try original.write(to: file)
        let manager = TodosManager(cache: FileSystemCache(fileURL: file))
        manager.addTodo(with: "Temporary")
        XCTAssertEqual(try Data(contentsOf: file), original)
    }
}
