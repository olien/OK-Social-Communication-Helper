// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "ClaudeTextEditor",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "ClaudeTextEditor",
            targets: ["ClaudeTextEditor"]
        )
    ],
    targets: [
        .executableTarget(
            name: "ClaudeTextEditor",
            dependencies: [],
            path: "Sources"
        )
    ]
)
