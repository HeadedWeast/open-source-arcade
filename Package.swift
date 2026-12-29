// swift-tools-version: 5.10
// Lets the game rules be tested with `swift test`, without a simulator.
// The app itself is built from OpenSourceArcade.xcodeproj.
import PackageDescription

let package = Package(
    name: "OpenSourceArcade",
    platforms: [.iOS(.v17), .macOS(.v14)],
    targets: [
        .target(name: "GameRules", path: "OpenSourceArcade", exclude: [
            "App", "Assets.xcassets", "Pages", "PrivacyInfo.xcprivacy", "Games/OpenBlocks/Views", "Games/OpenMerge/Views",
        ], sources: ["Shared", "Games/OpenBlocks/Rules", "Games/OpenMerge/Rules"]),
        .testTarget(name: "OpenBlocksTests", dependencies: ["GameRules"], path: "Tests/OpenBlocks"),
        .testTarget(name: "OpenMergeTests", dependencies: ["GameRules"], path: "Tests/OpenMerge"),
        .testTarget(name: "SharedTests", dependencies: ["GameRules"], path: "Tests/Shared"),
    ]
)
