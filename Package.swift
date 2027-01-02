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
            "Games/Open2048/Views", "Games/OpenNetwork/Views", "Games/OpenMines/Views", "Games/Solitaire/Views",
            "Games/Connect/Views", "Games/Fit/Views", "Games/Nonograms/Views", "Games/Traffic/Views",
            "Games/Escape/Views",
        ], sources: [
            "Shared", "Games/OpenBlocks/Rules", "Games/OpenMerge/Rules", "Games/Open2048/Rules", "Games/OpenNetwork/Rules",
            "Games/OpenMines/Rules", "Games/Solitaire/Rules", "Games/Connect/Rules", "Games/Fit/Rules", "Games/Nonograms/Rules",
            "Games/Traffic/Rules", "Games/Escape/Rules",
        ]),
        .testTarget(name: "OpenBlocksTests", dependencies: ["GameRules"], path: "Tests/OpenBlocks"),
        .testTarget(name: "OpenMergeTests", dependencies: ["GameRules"], path: "Tests/OpenMerge"),
        .testTarget(name: "Open2048Tests", dependencies: ["GameRules"], path: "Tests/Open2048"),
        .testTarget(name: "OpenNetworkTests", dependencies: ["GameRules"], path: "Tests/OpenNetwork"),
        .testTarget(name: "OpenMinesTests", dependencies: ["GameRules"], path: "Tests/OpenMines"),
        .testTarget(name: "SolitaireTests", dependencies: ["GameRules"], path: "Tests/Solitaire"),
        .testTarget(name: "ConnectTests", dependencies: ["GameRules"], path: "Tests/Connect"),
        .testTarget(name: "FitTests", dependencies: ["GameRules"], path: "Tests/Fit"),
        .testTarget(name: "NonogramsTests", dependencies: ["GameRules"], path: "Tests/Nonograms"),
        .testTarget(name: "TrafficTests", dependencies: ["GameRules"], path: "Tests/Traffic"),
        .testTarget(name: "EscapeTests", dependencies: ["GameRules"], path: "Tests/Escape"),
        .testTarget(name: "SharedTests", dependencies: ["GameRules"], path: "Tests/Shared"),
    ]
)
