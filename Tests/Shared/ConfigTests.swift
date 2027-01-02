import Foundation
import Testing
@testable import GameRules

private func file(_ text: String) -> Data { Data(text.utf8) }

@Test func sharedConfigsComeBackTheSame() throws {
    var blocks = BlocksSettings.weast
    blocks.pieceCount = 5
    let one = GameConfig(name: "Five: hard/fast", settings: blocks)
    let oneBack = try GameConfig<BlocksSettings>(file: one.file)
    #expect(oneBack.settings == blocks && oneBack.name == one.name)
    #expect(oneBack.id != one.id)
    #expect(one.fileName == "Five- hard-fast (Blocks).json")

    var merge = MergeSettings.weast
    merge.look = .emoji
    merge.mark = .dots
    merge.bounce = 0.9
    merge.setEmoji("🐙", forLevel: 10)
    let two = GameConfig(name: "Octopus", settings: merge)
    let twoBack = try GameConfig<MergeSettings>(file: two.file)
    #expect(twoBack.settings == merge)

    var tiles = TilesSettings()
    tiles.gridSize = 10
    tiles.newTiles = 6
    tiles.video = .tallRight
    let three = GameConfig(name: "Big", settings: tiles)
    #expect(try GameConfig<TilesSettings>(file: three.file).settings == tiles)

    var network = NetworkSettings()
    network.gridSize = 11
    network.wraps = true
    let four = GameConfig(name: "Office", settings: network)
    #expect(try GameConfig<NetworkSettings>(file: four.file).settings == network)

    var mines = MinesSettings()
    mines.gridSize = 14
    mines.amount = .extreme
    mines.noGuessing = false
    let five = GameConfig(name: "Danger", settings: mines)
    #expect(try GameConfig<MinesSettings>(file: five.file).settings == mines)

    var solitaire = SolitaireSettings()
    solitaire.drawCount = 3
    solitaire.isWinnable = false
    let six = GameConfig(name: "Vegas", settings: solitaire)
    #expect(try GameConfig<SolitaireSettings>(file: six.file).settings == solitaire)

    var connect = ConnectSettings()
    connect.gridSize = 11
    connect.video = .tallLeft
    let seven = GameConfig(name: "Tangle", settings: connect)
    #expect(try GameConfig<ConnectSettings>(file: seven.file).settings == connect)

    var fit = FitSettings()
    fit.gridSize = 9
    fit.pieces = .five
    let eight = GameConfig(name: "Planks", settings: fit)
    #expect(try GameConfig<FitSettings>(file: eight.file).settings == fit)

    var nonograms = NonogramSettings()
    nonograms.crossesOff = false
    nonograms.video = .tallRight
    let nine = GameConfig(name: "Sharp", settings: nonograms)
    #expect(try GameConfig<NonogramSettings>(file: nine.file).settings == nonograms)

    var traffic = TrafficSettings()
    traffic.gridSize = 10
    traffic.stops = 3
    let ten = GameConfig(name: "Monday", settings: traffic)
    #expect(try GameConfig<TrafficSettings>(file: ten.file).settings == traffic)

    var escape = EscapeSettings()
    escape.gridSize = 7
    escape.difficulty = .expert
    let eleven = GameConfig(name: "Tight", settings: escape)
    #expect(try GameConfig<EscapeSettings>(file: eleven.file).settings == escape)
}

@Test func weastsConfigsAreValid() throws {
    let blocks = try GameConfig<BlocksSettings>(file: GameConfig<BlocksSettings>.weast.file)
    #expect(blocks.settings == BlocksSettings.weast)
    let merge = try GameConfig<MergeSettings>(file: GameConfig<MergeSettings>.weast.file)
    #expect(merge.settings == MergeSettings.weast)
    let tiles = try GameConfig<TilesSettings>(file: GameConfig<TilesSettings>.weast.file)
    #expect(tiles.settings == TilesSettings.weast)
    let network = try GameConfig<NetworkSettings>(file: GameConfig<NetworkSettings>.weast.file)
    #expect(network.settings == NetworkSettings.weast)
    #expect(BlocksSettings.weast.customPieces.first?.shape.cells.count == 9)
}

@Test func configsForAnotherGameAreRefused() {
    let blocks = GameConfig<BlocksSettings>.weast.file
    #expect { _ = try GameConfig<MergeSettings>(file: blocks) } throws: { $0 as? ConfigError == .otherGame }
}

@Test(arguments: ["", "hello", "[]", "{}", #"{"game":"open-blocks"}"#])
func otherFilesAreRefused(text: String) {
    #expect { _ = try GameConfig<BlocksSettings>(file: file(text)) } throws: { $0 as? ConfigError == .unreadable }
}

@Test func hugeFilesAreRefused() {
    let spaces = Data(repeating: 32, count: GameConfig<BlocksSettings>.biggestFile)
    let config = GameConfig<BlocksSettings>.weast.file + spaces
    #expect(throws: ConfigError.self) { _ = try GameConfig<BlocksSettings>(file: config) }
}

@Test func badSettingsFallBackToTheDefaults() throws {
    let blocks = try GameConfig<BlocksSettings>(file: file(#"""
        {"game":"open-blocks","name":"  ","settings":{"gridSize":5000,"pieceCount":-1,"dealStyle":"cheat",
        "dragSpeed":99,"video":7,"new":true,"customPieces":[
        {"id":"090B9D93-9470-44DC-80A8-CA467371CE99","anyDirection":true,"shape":{"color":0,"cells":[{"row":0,"col":9000000000000000000}]}},
        {"id":"090B9D93-9470-44DC-80A8-CA467371CE98","anyDirection":true,"shape":{"color":-4,"cells":[{"row":0,"col":0}]}},
        {"id":"090B9D93-9470-44DC-80A8-CA467371CE97","anyDirection":true,"shape":{"color":1,"cells":[]}}]}}
        """#))
    #expect(blocks.settings == BlocksSettings())
    #expect(blocks.name == "My Config")

    let merge = try GameConfig<MergeSettings>(file: file(#"""
        {"game":"open-merge","name":"x","settings":{"size":"endless","rigidity":-3,"bounce":50,"emoji":["a"],"look":"emoji"}}
        """#))
    #expect(merge.settings.look == .emoji)
    #expect(merge.settings.world == MergeWorld())
    #expect(merge.settings.emoji == MergeSettings.defaultEmoji)

    let tiles = try GameConfig<TilesSettings>(file: file(#"{"game":"open-2048","name":"x","settings":{"gridSize":900,"newTiles":0}}"#))
    #expect(tiles.settings == TilesSettings())

    let network = try GameConfig<NetworkSettings>(file: file(#"{"game":"open-network","name":"x","settings":{"gridSize":2,"wraps":"no"}}"#))
    #expect(network.settings == NetworkSettings())

    let mines = try GameConfig<MinesSettings>(file: file(#"{"game":"open-mines","name":"x","settings":{"gridSize":99,"amount":"lots"}}"#))
    #expect(mines.settings == MinesSettings())

    let solitaire = try GameConfig<SolitaireSettings>(file: file(#"{"game":"solitaire","name":"x","settings":{"drawCount":2,"isWinnable":5}}"#))
    #expect(solitaire.settings == SolitaireSettings())

    let connect = try GameConfig<ConnectSettings>(file: file(#"{"game":"connect","name":"x","settings":{"gridSize":40,"video":"round"}}"#))
    #expect(connect.settings == ConnectSettings())

    let nonograms = try GameConfig<NonogramSettings>(file: file(#"{"game":"nonograms","name":"x","settings":{"crossesOff":3}}"#))
    #expect(nonograms.settings == NonogramSettings())

    let traffic = try GameConfig<TrafficSettings>(file: file(#"{"game":"traffic","name":"x","settings":{"gridSize":3,"stops":50}}"#))
    #expect(traffic.settings == TrafficSettings())

    let escape = try GameConfig<EscapeSettings>(file: file(#"{"game":"escape","name":"x","settings":{"gridSize":12,"difficulty":"no"}}"#))
    #expect(escape.settings == EscapeSettings())
}

@Test func longNamesAreCut() {
    let config = GameConfig(name: String(repeating: "a", count: 5000) + "\n", settings: MergeSettings())
    #expect(config.name.count == GameConfig<MergeSettings>.longestName)
}
