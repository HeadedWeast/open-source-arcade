// swift-tools-version: 5.10
// Lets the game rules be tested with `swift test`, without a simulator.
// The app itself is built from OpenGrid.xcodeproj.
import PackageDescription

let package = Package(
    name: "OpenGridGame",
    platforms: [.iOS(.v17), .macOS(.v14)],
    targets: [
        .target(name: "OpenGridGame", path: "OpenGrid/Game"),
        .testTarget(name: "OpenGridGameTests", dependencies: ["OpenGridGame"], path: "Tests"),
    ]
)
