import CoreGraphics
import Foundation
import Testing
@testable import GameRules

/// One row on an otherwise empty board, after sliding left. The new tile lands elsewhere or
/// in the row's empty cells, so only the tiles that slid are compared.
private func slideLeft(_ row: [Int]) -> (row: [Int], score: Int) {
    var game = TilesGame(levels: [row] + Array(repeating: Array(repeating: 0, count: row.count), count: row.count - 1))
    let newest = { (game: TilesGame) in game.tiles.last! }
    guard game.slide(.left) != nil else { return (row, 0) }
    var levels = game.levels
    levels[newest(game).row][newest(game).col] = 0
    return (levels[0], game.score)
}

@Test func matchingTilesMergeOncePerTurn() {
    #expect(slideLeft([1, 1, 0, 0]) == ([2, 0, 0, 0], 4))
    #expect(slideLeft([1, 0, 0, 1]) == ([2, 0, 0, 0], 4))
    #expect(slideLeft([1, 1, 1, 1]) == ([2, 2, 0, 0], 8))
    // The 4 that was just made doesn't merge again.
    #expect(slideLeft([1, 1, 2, 0]) == ([2, 2, 0, 0], 4))
    // The pair nearest the edge goes first.
    #expect(slideLeft([1, 1, 1, 0]) == ([2, 1, 0, 0], 4))
    #expect(slideLeft([1, 2, 1, 2]) == ([1, 2, 1, 2], 0))
    #expect(slideLeft([10, 10, 0, 0]) == ([11, 0, 0, 0], 2048))
}

@Test func tilesSlideEveryWay() throws {
    let start = [[0, 0, 0, 0], [0, 1, 0, 2], [0, 0, 0, 0], [0, 1, 0, 0]]
    func after(_ direction: Direction) throws -> Set<[Int]> {
        var game = TilesGame(levels: start)
        game.slide(direction)
        return Set(game.tiles.dropLast().map { [$0.level, $0.row, $0.col] })
    }
    #expect(try after(.up) == [[2, 0, 1], [2, 0, 3]])
    #expect(try after(.down) == [[2, 3, 1], [2, 3, 3]])
    #expect(try after(.left) == [[1, 1, 0], [2, 1, 1], [1, 3, 0]])
    #expect(try after(.right) == [[2, 1, 3], [1, 1, 2], [1, 3, 3]])
}

@Test func turnsThatMoveNothingDoNotCount() {
    var game = TilesGame(levels: [[1, 2, 0, 0], [3, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
    let before = game
    let slid = game.slide(.left)
    #expect(slid == nil)
    #expect(game == before)
}

/// Both halves of a pair are shown sliding to the same place.
@Test func slidTilesKeepTheirIdentity() throws {
    var game = TilesGame(levels: [[1, 0, 0, 1], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
    let ids = Set(game.tiles.map(\.id))
    let result = game.slide(.left)
    let slid = try #require(result)
    #expect(Set(slid.map(\.id)) == ids)
    #expect(slid.allSatisfy { $0.row == 0 && $0.col == 0 && $0.level == 1 })
    #expect(game.tiles.count == 2)
    // One of the pair is what doubles, so it's never replaced on screen.
    #expect(game.tiles.contains { $0.level == 2 && $0.col == 0 && ids.contains($0.id) })
}

@Test func fullBoardsEndOnlyWithoutMatches() {
    let stuck = [[1, 2, 1, 2], [2, 1, 2, 1], [1, 2, 1, 2], [2, 1, 2, 1]]
    #expect(TilesGame(levels: stuck).isOver)
    var across = stuck, down = stuck, open = stuck
    across[3] = [2, 1, 3, 3]
    down[2][3] = 1
    open[1][1] = 0
    #expect(!TilesGame(levels: across).isOver)
    #expect(!TilesGame(levels: down).isOver)
    #expect(!TilesGame(levels: open).isOver)
}

/// Plays random turns on every size, checking that nothing is lost, doubled up or off the board.
@Test(arguments: TilesGame.sizes, [1, 3, 10])
func wholeGamesAddUp(size: Int, newTiles: Int) {
    var game = TilesGame(size: size, newTiles: newTiles)
    #expect(game.tiles.count == 2)
    var turns = 0
    while !game.isOver, turns < 800 {
        let ids = Set(game.tiles.map(\.id))
        let total = game.tiles.map(\.value).reduce(0, +)
        var slid: [Tile]?
        for direction in Direction.allCases.shuffled() where slid == nil { slid = game.slide(direction) }
        // Each merge leaves one tile fewer, and everything else that's new was added.
        let left = Set((slid ?? []).map { $0.row * size + $0.col }).count
        let count = game.tiles.count - left
        #expect(slid.map { Set($0.map(\.id)) } == ids)
        #expect(count == min(newTiles, size * size - left))
        turns += 1
        let added = game.tiles.map(\.value).reduce(0, +) - total
        #expect((2 * count...4 * count).contains(added))
        #expect(Set(game.tiles.map { $0.row * size + $0.col }).count == game.tiles.count)
        #expect(Set(game.tiles.map(\.id)).count == game.tiles.count)
        #expect(game.tiles.allSatisfy { (0..<size).contains($0.row) && (0..<size).contains($0.col) })
    }
    if game.isOver {
        let isStuck = Direction.allCases.allSatisfy { game.slide($0) == nil }
        #expect(isStuck)
    }
}

@Test func aTenthOfNewTilesAreFours() {
    let fours = (0..<4000).map { _ in TilesGame(size: 4).tiles.filter { $0.level == 2 }.count }.reduce(0, +)
    #expect((600...1000).contains(fours)) // 800 of 8000 expected
}

@Test func labelsStayShort() {
    let labels = [1, 11, 16, 17, 19, 20, 29, 30].map { Tile.label(forLevel: $0) }
    #expect(labels == ["2", "2048", "65536", "131K", "524K", "1M", "512M", "1B"])
    #expect(Tile.label(forLevel: 13, isSmall: true) == "8192")
    #expect(Tile.label(forLevel: 14, isSmall: true) == "16K")
    #expect((1...101).allSatisfy { Tile.label(forLevel: $0).count <= 5 || $0 > 40 })
}

@Test(arguments: TilesGame.sizes, VideoSpace.allCases)
func boardFitsBelowTheVideo(gridSize: Int, video: VideoSpace) {
    // An iPhone SE, 17 and 17 Pro Max, inside their safe areas.
    for size in [CGSize(width: 375, height: 647), CGSize(width: 402, height: 778), CGSize(width: 440, height: 860)] {
        let layout = BoardLayout(size: size, gridSize: gridSize, video: video)
        let least = video.isTall ? size.width * ScreenLayout.tallVideoShare * 16 / 9 : size.width * 9 / 16
        #expect(layout.videoSize.height >= least - 0.01)
        #expect(layout.boardWidth <= size.width - 2 * ScreenLayout.sideMargin)
        let controls = video.isTall ? 0 : BoardLayout.controlsHeight
        #expect(abs(layout.videoSize.height + layout.boardWidth + 2 * BoardLayout.gap + controls - size.height) < 0.01)
        #expect(layout.cellSize >= 24)
    }
}
