# Todos CLI

An interactive Swift command-line app for managing a task list. Requires Swift 5.9 or later.

From the project directory, run `swift run todos` to start the app or `swift test` to run the XCTest suite.

| Command | Action |
| --- | --- |
| `add` | Enter a task title at the next prompt. New tasks start as pending. |
| `list` | Show numbered tasks with ❌ for pending and ✅ for completed. |
| `toggle` | Enter a task number to switch its completion status. |
| `delete` | Enter a task number to remove it. |
| `exit` | Close the app. |

Task numbers start at 1 and change after deletion. Use `list` to see the current numbers.

The app saves changes automatically in `~/.todos-cli/todos.json` and loads them the next time it starts. The manager also accepts an `InMemoryCache` for session-only storage.
