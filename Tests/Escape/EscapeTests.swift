import Foundation
import Testing
@testable import GameRules

/// The first car is held in by one that has to go down, past another.
private let small = EscapePuzzle(
    size: 5, sliders: [
        EscapeCar(isVertical: false, lane: 1, length: 2, color: 0),
        EscapeCar(isVertical: true, lane: 3, length: 3, color: 0),
        EscapeCar(isVertical: false, lane: 4, length: 2, color: 1),
    ],
    exit: .right, start: [0, 0, 3], fewest: 3
)

@Test func carsSlideAlongTheirLanes() {
    var game = EscapeGame(puzzle: small)
    #expect(game.slider(at: 5) == 0 && game.slider(at: 13) == 1 && game.slider(at: 24) == 2 && game.slider(at: 0) == nil)
    #expect(game.room(for: 0) == 0...1 && game.room(for: 1) == 0...1 && game.room(for: 2) == 0...3)
    let blocked = game.slide(0, to: 3), same = game.slide(0, to: 0)
    #expect(!blocked && !same && game.moves == 0)
    game.slide(2, to: 1)
    game.slide(1, to: 2)
    game.slide(0, to: 3)
    #expect(game.isSolved && game.moves == 3 && !game.canUndo)
    let late = game.slide(0, to: 0)
    #expect(!late)
}

@Test func slidingTheSameCarIsOneMove() {
    var game = EscapeGame(puzzle: small)
    game.slide(2, to: 2)
    game.slide(2, to: 0)
    #expect(game.moves == 1)
    game.slide(0, to: 1)
    game.slide(0, to: 0)
    #expect(game.moves == 1 && game.places == [0, 0, 0])
    game.undo()
    #expect(game == game.restarted && !game.canUndo)
}

/// Every difficulty, on every side, solved with hints only.
@Test(arguments: EscapeGame.sizes, EscapeDifficulty.allCases) func escapesCanBeSolved(size: Int, difficulty: EscapeDifficulty) throws {
    for _ in 0..<4 {
        let made = try #require(EscapeMaker.make(size: size, difficulty: difficulty))
        #expect(difficulty.moves(size: size).contains(made.fewest))
        let cells = zip(made.sliders, made.start).flatMap { $0.cells(at: $1, size: size) }
        #expect(Set(cells).count == cells.count && cells.allSatisfy { (0..<size * size).contains($0) })
        #expect(made.sliders[0].isVertical == made.exit.isVertical && made.sliders[0].length == 2)
        #expect((1..<size - 1).contains(made.sliders[0].lane))
        #expect(!made.sliders.dropFirst().contains { $0.isVertical == made.exit.isVertical && $0.lane == made.sliders[0].lane })
        #expect(EscapeSolver(made).solution(from: made.start)?.count == made.fewest)

        // A few random moves first. It can still be solved after them.
        var game = EscapeGame(puzzle: made)
        for _ in 0..<5 {
            let slider = made.sliders.indices.randomElement()!
            if let place = game.room(for: slider).randomElement(), slider != 0 { game.slide(slider, to: place) }
        }
        var hints = 0
        while !game.isSolved, hints < 200 {
            let next = try #require(game.nextMove())
            let slid = game.slide(next.slider, to: next.to)
            #expect(slid)
            hints += 1
        }
        #expect(game.isSolved && game.moves >= made.fewest)
    }
}

@Test func turnedEscapesAreTheSame() {
    for exit in EscapePuzzle.Exit.allCases {
        let turned = small.turned(to: exit)
        #expect(turned.exit == exit && EscapeSolver(turned).solution(from: turned.start)?.count == 3)
    }
    #expect(small.turned(to: .top).sliders[1] == EscapeCar(isVertical: false, lane: 1, length: 3, color: 0))
}

@Test func makingAnEscapeCanBeCancelled() {
    #expect(EscapeMaker.make(size: 7, difficulty: .expert) { true } == nil)
}

@Test func savedEscapesComeBack() throws {
    var game = EscapeGame(puzzle: small)
    game.slide(2, to: 0)
    game.countHint()
    let back = try JSONDecoder().decode(EscapeGame.self, from: JSONEncoder().encode(game))
    #expect(back == game && back.hints == 1)
}
