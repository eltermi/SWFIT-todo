import Foundation

struct Todo: Codable, CustomStringConvertible {
    let id: UUID
    let title: String
    var isCompleted: Bool

    init(id: UUID = UUID(), title: String, isCompleted: Bool = false) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
    }

    var description: String {
        "\(isCompleted ? "✅" : "❌") \(title)"
    }
}

protocol Cache {
    func save(todos: [Todo])
    func load() -> [Todo]?
}

final class InMemoryCache: Cache {
    private var todos: [Todo]?

    func save(todos: [Todo]) {
        self.todos = todos
    }

    func load() -> [Todo]? { todos }
}

final class FileSystemCache: Cache {
    private let fileURL: URL
    private var loadFailed = false

    init(fileURL: URL) {
        self.fileURL = fileURL
    }

    func load() -> [Todo]? {
        do {
            let data = try Data(contentsOf: fileURL)
            let todos = try JSONDecoder().decode([Todo].self, from: data)
            loadFailed = false
            return todos
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            loadFailed = false
            return nil
        } catch {
            loadFailed = true
            report("Could not load tasks from \(fileURL.path). Changes will be kept in memory to protect the existing file.")
            return nil
        }
    }

    func save(todos: [Todo]) {
        guard !loadFailed else { return }
        do {
            let data = try JSONEncoder().encode(todos)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            report("Could not save tasks to \(fileURL.path). Changes are only in memory.")
        }
    }

    private func report(_ message: String) {
        FileHandle.standardError.write(Data((message + "\n").utf8))
    }
}

final class TodosManager {
    private let cache: Cache
    private(set) var todos: [Todo]

    init(cache: Cache) {
        self.cache = cache
        todos = cache.load() ?? []
    }

    func listTodos() {
        if todos.isEmpty { print("No tasks yet.") }
        for (index, todo) in todos.enumerated() {
            print("\(index + 1). \(todo)")
        }
    }

    func addTodo(with title: String) {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            print("Enter a nonempty title.")
            return
        }
        todos.append(Todo(title: title))
        cache.save(todos: todos)
        print("📌 Added: \(title)")
    }

    func toggleCompletion(forTodoAtIndex index: Int) {
        guard todos.indices.contains(index) else {
            print("No task at that number.")
            return
        }
        todos[index].isCompleted.toggle()
        cache.save(todos: todos)
        print(todos[index])
    }

    func deleteTodo(atIndex index: Int) {
        guard todos.indices.contains(index) else {
            print("No task at that number.")
            return
        }
        let removed = todos.remove(at: index)
        cache.save(todos: todos)
        print("🗑️ Deleted: \(removed.title)")
    }
}

final class App {
    enum Command: String, CaseIterable {
        case add, list, toggle, delete, exit
    }

    private let manager: TodosManager

    init(manager: TodosManager) {
        self.manager = manager
    }

    func run() {
        let commands = Command.allCases.map(\.rawValue).joined(separator: ", ")
        print("Todos CLI — commands: \(commands)")
        while let input = prompt("> ") {
            guard let command = Command(rawValue: input.lowercased()) else {
                print("Unknown command. Choose from: \(commands)")
                continue
            }
            switch command {
            case .add:
                guard let title = prompt("Task title: ") else { return }
                manager.addTodo(with: title)
            case .list:
                manager.listTodos()
            case .toggle, .delete:
                guard let value = prompt("Task number: ") else { return }
                guard let number = Int(value), number > 0 else {
                    print("Enter a positive task number from the list.")
                    continue
                }
                if command == .toggle {
                    manager.toggleCompletion(forTodoAtIndex: number - 1)
                } else {
                    manager.deleteTodo(atIndex: number - 1)
                }
            case .exit:
                print("👋 Goodbye!")
                return
            }
        }
    }

    private func prompt(_ message: String) -> String? {
        print(message, terminator: "")
        fflush(stdout)
        return readLine()?.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

let storageDirectory = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent(".todos-cli", isDirectory: true)
let cache = FileSystemCache(fileURL: storageDirectory.appendingPathComponent("todos.json"))
App(manager: TodosManager(cache: cache)).run()
