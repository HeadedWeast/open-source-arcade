import CoreGraphics
import Foundation
import Testing
@testable import GameRules

/// Every way to place the groups, to check the quick way against.
private func slowDeduce(_ line: [Bool?], clues: [Int]) -> [Bool?]? {
    let fits = (0..<1 << line.count).map { bits in line.indices.map { bits >> $0 & 1 == 1 } }.filter { filled in
        NonogramSolver.clues(of: filled) == clues && zip(line, filled).allSatisfy { $0 == nil || $0 == $1 }
    }
    guard let first = fits.first else { return nil }
    return line.indices.map { index in fits.allSatisfy { $0[index] == first[index] } ? first[index] : nil }
}

private let snake = NonogramPicture(name: "Test", rows: ["###.", "..#.", "####", "#..."])

@Test func cluesCountGroups() {
    #expect(NonogramSolver.clues(of: [true, true, false, true]) == [2, 1])
    #expect(NonogramSolver.clues(of: [false, false]) == [])
    let game = NonogramGame(snake)
    #expect(game.rowClues == [[3], [1], [4], [1]])
    #expect(game.colClues == [[1, 2], [1, 1], [3], [1]])
}

@Test func sizesCoverEveryPicture() {
    #expect(NonogramPicture.sizes == [8, 10, 12])
}

@Test func deducingMatchesTryingEverything() {
    for _ in 0..<1500 {
        let count = Int.random(in: 1...8)
        let answer = (0..<count).map { _ in Int.random(in: 0..<5) < 3 }
        // Sometimes wrong, so that there's no way to fit the numbers.
        let line = answer.map { Int.random(in: 0..<3) > 0 ? nil : Int.random(in: 0..<20) == 0 ? !$0 : $0 }
        let clues = NonogramSolver.clues(of: answer)
        #expect(NonogramSolver.deduce(line, clues: clues) == slowDeduce(line, clues: clues))
    }
}

@Test func thereAreAHundredDifferentPuzzles() {
    let all = NonogramPicture.all
    #expect(all.count == 100)
    #expect(Set(all.map(\.name)).count == all.count)
    #expect([8, 10, 12].map { size in all.filter { $0.size == size }.count } == [30, 40, 30])
    var seen: [[Bool]: String] = [:]
    for picture in all {
        #expect(picture.cells.count == picture.size * picture.size)
        let rows = (0..<picture.size).map { Array(picture.cells[$0 * picture.size..<($0 + 1) * picture.size]) }
        // The same picture, flipped or turned.
        let turned = rows.indices.map { col in rows.map { $0[col] } }
        for version in [rows, turned] {
            for cells in [version, version.map { $0.reversed() }, version.reversed(), version.reversed().map { $0.reversed() }] {
                let other = seen.updateValue(picture.name, forKey: Array(cells.joined()))
                #expect(other == nil || other == picture.name)
            }
        }
    }
}

/// This also proves that there's only one answer.
@Test(arguments: NonogramPicture.all.map(\.name))
func everyPuzzleCanBeSolvedWithoutGuessing(name: String) throws {
    let picture = try #require(NonogramPicture.all.first { $0.name == name })
    let game = NonogramGame(picture)
    #expect(NonogramSolver.solve(rows: game.rowClues, cols: game.colClues) == picture.cells)
}

@Test func strokesStayInOneLine() {
    var game = NonogramGame(snake)
    game.startStroke(at: 0, with: .filled)
    game.moveStroke(to: 2)
    game.moveStroke(to: 15) // Slips down, but stays in the row.
    game.endStroke()
    #expect(game.marks.indices.filter { game.marks[$0] == .filled } == [0, 1, 2, 3])
    game.undo()
    #expect(!game.isStarted)
    #expect(!game.canUndo)
    game.startStroke(at: 1, with: .crossed)
    game.moveStroke(to: 13)
    game.endStroke()
    #expect(game.marks.indices.filter { game.marks[$0] == .crossed } == [1, 5, 9, 13])
}

@Test func strokesLeaveOtherMarksAlone() {
    var game = NonogramGame(snake)
    game.startStroke(at: 1, with: .crossed)
    game.endStroke()
    game.startStroke(at: 0, with: .filled)
    game.moveStroke(to: 3)
    game.endStroke()
    #expect(game.marks.prefix(4) == [.filled, .crossed, .filled, .filled])
    // Starting on a filled square clears, and only filled ones.
    game.startStroke(at: 0, with: .filled)
    game.moveStroke(to: 3)
    game.endStroke()
    #expect(game.marks.prefix(4) == [nil, .crossed, nil, nil])
    // Starting on a cross replaces it.
    game.startStroke(at: 1, with: .filled)
    game.endStroke()
    #expect(game.marks[1] == .filled)
}

@Test func solvingNeedsExactlyThePicture() {
    var game = NonogramGame(snake)
    for cell in snake.cells.indices where snake.cells[cell] {
        #expect(!game.isSolved)
        game.startStroke(at: cell, with: .filled)
        game.endStroke()
    }
    #expect(game.isSolved)
    #expect(game.finishedLines.allSatisfy { $0 })
    #expect(!game.canUndo)
    let before = game
    game.startStroke(at: 3, with: .filled)
    game.endStroke()
    game.hint()
    #expect(game == before)
}

@Test func hintsFixMistakesAndThenSolveEveryPuzzle() {
    for picture in NonogramPicture.all {
        var game = NonogramGame(picture)
        let wrong = picture.cells.firstIndex(of: false)!
        game.startStroke(at: wrong, with: .filled)
        game.endStroke()
        game.hint()
        #expect(!game.isStarted)
        var count = 0
        while !game.isSolved, count < 200 {
            let before = game.marks
            game.hint()
            #expect(game.marks != before)
            #expect(zip(game.marks, picture.cells).allSatisfy { $0 == nil || ($0 == .filled) == $1 })
            count += 1
        }
        #expect(game.isSolved)
        #expect(game.hints == count + 1)
    }
}

@Test func progressIsSaved() throws {
    var game = NonogramGame(NonogramPicture.all[5])
    game.hint()
    game.startStroke(at: 3, with: .crossed)
    game.endStroke()
    let saved = try JSONEncoder().encode(game)
    #expect(try JSONDecoder().decode(NonogramGame.self, from: saved) == game)
    let unknown = String(decoding: saved, as: UTF8.self).replacingOccurrences(of: game.picture.name, with: "Nothing")
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(NonogramGame.self, from: Data(unknown.utf8)) }
}

/// Usable screen sizes, inside the safe area, from iPhone SE to Pro Max.
@Test(arguments: [(375, 647), (375, 728), (393, 759), (402, 778), (440, 860)])
func puzzlesFitAroundVideo(width: Int, height: Int) {
    let screen = CGSize(width: width, height: height)
    for picture in NonogramPicture.all {
        let game = NonogramGame(picture)
        for video in VideoSpace.allCases {
            let layout = NonogramLayout(size: screen, rowClues: game.rowClues, colClues: game.colClues, video: video)
            #expect(layout.cellSize >= 16)
            #expect(layout.boardWidth + layout.clueWidth <= screen.width - 20 + 0.01)
            let tray = video.isTall ? 0 : NonogramLayout.trayHeight + BoardLayout.controlsHeight
            #expect(layout.videoSize.height + layout.boardWidth + layout.clueHeight + 2 * BoardLayout.gap + tray <= screen.height + 0.01)
            #expect(layout.videoSize.height >= layout.videoSize.width * (video.isTall ? 16 / 9 : 9 / 16) - 0.01)
        }
    }
}

// MARK: Drawn by players

private let drawnSnake = NonogramDrawing(
    name: "Snake", size: 5, cells: ["###..", "..#..", "#####", "#....", "#...."].joined().map { $0 == "#" }
)

@Test func drawingsNeedOneAnswer() {
    #expect(drawnSnake.isReady)
    #expect(!NonogramDrawing(name: "", size: 5, cells: Array(repeating: false, count: 25)).isReady)
    // Two squares on a diagonal could go either way.
    let diagonal = (0..<25).map { $0 == 0 || $0 == 6 }
    #expect(!NonogramDrawing(name: "", size: 5, cells: diagonal).isReady)
    #expect(NonogramDrawing.unclear(size: 5, cells: diagonal) == [0, 1, 5, 6])
}

@Test func fixingMakesAPictureClearer() {
    var finished = 0
    for round in 0..<40 {
        let size = NonogramDrawing.sizes[round % 4]
        // About as full as a real picture.
        var cells = (0..<size * size).map { _ in Int.random(in: 0..<100) < 55 }
        var left = NonogramDrawing.unclear(size: size, cells: cells).count
        while left > 0, let cell = NonogramDrawing.fix(size: size, cells: cells) {
            cells[cell].toggle()
            let now = NonogramDrawing.unclear(size: size, cells: cells).count
            #expect(now < left)
            left = now
        }
        if left == 0 { finished += 1 }
    }
    #expect(finished >= 36)
}

@Test func sharedDrawingsComeBackHidden() throws {
    let copy = try NonogramDrawing(file: drawnSnake.file)
    #expect(copy.cells == drawnSnake.cells)
    #expect(copy.name == "Snake")
    #expect(copy.isImported)
    #expect(copy.id != drawnSnake.id)
    #expect(!drawnSnake.fileName.contains("Snake"))
}

@Test func badFilesAreTurnedAway() {
    func file(_ rows: [String], kind: String = "nonogram-puzzle") -> Data {
        try! JSONSerialization.data(withJSONObject: ["kind": kind, "name": "Test", "rows": rows])
    }
    let good = ["###..", "..#..", "#####", "#....", "#...."]
    #expect(throws: Never.self) { try NonogramDrawing(file: file(good)) }
    let bad = [
        Data(), Data("{}".utf8), file(good, kind: "other"), file([]), file(Array(good.dropLast())), file(["#"]),
        file(good.dropLast() + ["#...."  + "."]), file(good.dropLast() + ["#..x."]),
        file(Array(repeating: String(repeating: "#", count: 50), count: 50)),
        GameConfig<NonogramSettings>.weast.file, Data(repeating: 32, count: NonogramDrawing.biggestFile + 1),
    ]
    for data in bad { #expect(throws: NonogramFileError.unreadable) { try NonogramDrawing(file: data) } }
    for rows in [Array(repeating: ".....", count: 5), ["#....", ".#...", ".....", ".....", "....."]] {
        #expect(throws: NonogramFileError.unclear) { try NonogramDrawing(file: file(rows)) }
    }
}

@Test func drawingNamesAreTidied() {
    func name(_ name: String) -> String { NonogramDrawing(name: name, size: 5, cells: drawnSnake.cells).name }
    #expect(name("  ") == "My Puzzle")
    #expect(name(" A\nB ") == "A B")
    #expect(name(String(repeating: "a", count: 99)).count == NonogramDrawing.longestName)
}

@Test func drawingsAndTheirProgressAreSaved() throws {
    let saved = try JSONEncoder().encode([drawnSnake])
    #expect(try JSONDecoder().decode([NonogramDrawing].self, from: saved) == [drawnSnake])
    var game = NonogramGame(drawnSnake.picture)
    game.hint()
    let back = try JSONDecoder().decode(NonogramGame.self, from: JSONEncoder().encode(game))
    #expect(back == game)
    #expect(back.picture == drawnSnake.picture)
}

@Test func canvasDrawsWithoutGaps() {
    var canvas = NonogramCanvas(size: 5)
    canvas.startStroke(at: 0)
    canvas.moveStroke(to: 24)
    canvas.moveStroke(to: 20)
    canvas.endStroke()
    #expect(canvas.cells.indices.filter { canvas.cells[$0] } == [0, 6, 12, 18, 20, 21, 22, 23, 24])
    // Starting on a filled square clears.
    canvas.startStroke(at: 24)
    canvas.moveStroke(to: 20)
    canvas.endStroke()
    #expect(canvas.cells.indices.filter { canvas.cells[$0] } == [0, 6, 12, 18])
    canvas.undo()
    canvas.undo()
    #expect(canvas.isBlank)
    #expect(!canvas.canUndo)
}

@Test func canvasResizesAroundTheMiddle() {
    var canvas = NonogramCanvas(drawnSnake)
    for size in [8, 12, 10, 5] { canvas.resize(to: size) }
    #expect(canvas.size == 5)
    #expect(canvas.cells.count == 25)
    #expect(canvas.cells.filter { $0 }.count > 5)
    for _ in 0..<4 { canvas.undo() }
    #expect(canvas == NonogramCanvas(drawnSnake))
    canvas.clear()
    #expect(canvas.isBlank)
    canvas.undo()
    #expect(canvas.cells == drawnSnake.cells)
}

/// Players can draw pictures with far more numbers than the ones that come with the app.
@Test(arguments: [(375, 647), (440, 860)])
func theBusiestDrawingsFitAroundVideo(width: Int, height: Int) {
    let screen = CGSize(width: width, height: height)
    for size in NonogramDrawing.sizes {
        let clues = Array(repeating: Array(repeating: 1, count: (size + 1) / 2), count: size)
        for video in VideoSpace.allCases {
            let layout = NonogramLayout(size: screen, rowClues: clues, colClues: clues, video: video)
            #expect(layout.cellSize >= 14)
            #expect(layout.boardWidth + layout.clueWidth <= screen.width - 20 + 0.01)
        }
    }
}
