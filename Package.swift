// swift-tools-version: 5.10
// Lets the game rules be tested with `swift test`, without a simulator.
// The app itself is built from OpenSourceArcade.xcodeproj.
import PackageDescription

let package = Package(
    name: "OpenSourceArcade",
    platforms: [.iOS(.v17), .macOS(.v14)],
    targets: [
        .target(name: "OpenBlocks", path: "OpenSourceArcade/Games/OpenBlocks/Rules"),
        .testTarget(name: "OpenBlocksTests", dependencies: ["OpenBlocks"], path: "Tests/OpenBlocks"),
        .target(name: "OpenMerge", path: "OpenSourceArcade/Games/OpenMerge/Rules"),
        .testTarget(name: "OpenMergeTests", dependencies: ["OpenMerge"], path: "Tests/OpenMerge"),
    ]
)
