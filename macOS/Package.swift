// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GazeCursorMac",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "GazeCursorMac",
            dependencies: [],
            path: ".",
            sources: [
                "GazeCursorMacApp.swift",
                "MacAppState.swift",
                "GazeServer.swift",
                "MenuBarView.swift",
                "../Shared/GazeProtocol.swift"
            ]
        )
    ]
)
