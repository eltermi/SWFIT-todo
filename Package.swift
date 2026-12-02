// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TodosCLI",
    products: [.executable(name: "todos", targets: ["Sources"])],
    targets: [
        .executableTarget(name: "Sources", path: "Sources/TodosCLI"),
        .testTarget(name: "AppTests", dependencies: ["Sources"], path: "Tests/AppTests")
    ]
)
