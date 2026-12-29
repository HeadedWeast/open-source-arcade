/// A grid with pairs of dots. Join each pair with a path, and fill the whole grid.
struct ConnectGame: Codable, Equatable {
    static let sizes = Array(5...ConnectSolver.biggestSize)
    static let defaultSize = 7

    let size: Int
    /// The path that joins each pair. There's no other way to solve the puzzle.
    let answer: [[Int]]
    /// What's been drawn for each pair, from one of its dots. Empty, or at least two cells.
    private(set) var paths: [[Int]]
    /// Drawing the same path again right after is still the same move.
    private(set) var moves = 0
    private(set) var hints = 0
    private var lastPair: Int?
    /// How things were before each change, with the latest last.
    private var history: [Step] = []
    /// The path that's being drawn. It isn't saved.
    private var drag: Drag?

    private struct Step: Codable, Equatable {
        let paths: [[Int]]
        let moves: Int
        let lastPair: Int?
    }

    private struct Drag: Equatable {
        let pair: Int
        /// The paths from before, so that ones it crosses come back if it's pulled away again.
        let before: [[Int]]
        var line: [Int]
        var hasMoved = false
    }

    private enum CodingKeys: CodingKey { case size, answer, paths, moves, hints, lastPair, history }

    init(size: Int) {
        self.init(size: size, answer: ConnectMaker.make(size: size))
    }

    init(size: Int, answer: [[Int]]) {
        self.size = size
        self.answer = answer
        paths = Array(repeating: [], count: answer.count)
    }

    /// The same puzzle with nothing drawn.
    var restarted: ConnectGame { ConnectGame(size: size, answer: answer) }

    // MARK: Looking

    func dots(of pair: Int) -> [Int] { [answer[pair][0], answer[pair][answer[pair].count - 1]] }

    private func pair(withDotAt cell: Int) -> Int? {
        answer.firstIndex { $0[0] == cell || $0[$0.count - 1] == cell }
    }

    func isJoined(_ pair: Int) -> Bool {
        guard let last = paths[pair].last, paths[pair].count > 1 else { return false }
        return dots(of: pair).contains(last)
    }

    var joined: Int { paths.indices.filter(isJoined).count }

    /// How much of the grid has paths, from 0 to 1.
    var filled: Double { Double(paths.map(\.count).reduce(0, +)) / Double(size * size) }

    var isSolved: Bool { drag == nil && joined == paths.count && filled == 1 }

    /// One for each pair.
    var fewestMoves: Int { answer.count }

    // MARK: Drawing

    /// Starts a new path from a dot, or goes on with one from wherever it's touched.
    mutating func startDrawing(at cell: Int) {
        stopDrawing()
        guard !isSolved else { return }
        if let pair = pair(withDotAt: cell) {
            drag = Drag(pair: pair, before: paths, line: [cell])
        } else if let pair = paths.firstIndex(where: { $0.contains(cell) }), let place = paths[pair].firstIndex(of: cell) {
            drag = Drag(pair: pair, before: paths, line: Array(paths[pair][...place]))
        }
    }

    /// Draws toward a cell, as far as it can go. It stops by itself when the puzzle is solved.
    mutating func draw(to target: Int) {
        // Touching a path without moving shouldn't cut it.
        guard var drag, drag.hasMoved || drag.line.last != target else { return }
        drag.hasMoved = true
        let ends = dots(of: drag.pair)
        while let head = drag.line.last, head != target {
            if let place = drag.line.firstIndex(of: target) {
                drag.line.removeSubrange((place + 1)...)
                break
            }
            // It's joined, so it can only go back.
            if drag.line.count > 1, ends.contains(head) { break }
            guard let next = steps(from: head, toward: target).first(where: { cell in
                let owner = pair(withDotAt: cell)
                return owner == nil || owner == drag.pair
            }) else { break }
            if let place = drag.line.firstIndex(of: next) {
                drag.line.removeSubrange((place + 1)...)
            } else {
                drag.line.append(next)
            }
        }
        paths = Self.paths(drag.before, with: drag.line, for: drag.pair)
        self.drag = drag
        if joined == paths.count, filled == 1 { stopDrawing() }
    }

    /// The cells next to one that are closer to another, starting with the straightest way.
    private func steps(from cell: Int, toward target: Int) -> [Int] {
        let down = target / size - cell / size, right = target % size - cell % size
        let vertical = down == 0 ? [] : [cell + size * down.signum()]
        let horizontal = right == 0 ? [] : [cell + right.signum()]
        return abs(down) > abs(right) ? vertical + horizontal : horizontal + vertical
    }

    /// Lifting the finger. A dot that was only tapped loses its path.
    mutating func stopDrawing() {
        guard let drag else { return }
        self.drag = nil
        if drag.line.count == 1 { paths[drag.pair] = [] }
        guard paths != drag.before else { return }
        record(drag.before, pair: drag.pair)
    }

    private mutating func record(_ before: [[Int]], pair: Int) {
        history.append(Step(paths: before, moves: moves, lastPair: lastPair))
        if pair != lastPair { moves += 1 }
        lastPair = pair
    }

    /// Puts a path on the grid, and cuts the ones it crosses.
    private static func paths(_ paths: [[Int]], with line: [Int], for pair: Int) -> [[Int]] {
        var paths = paths
        let cells = Set(line)
        for other in paths.indices where other != pair {
            guard let first = paths[other].firstIndex(where: cells.contains) else { continue }
            paths[other].removeSubrange(first...)
            // A dot by itself isn't a path.
            if paths[other].count < 2 { paths[other] = [] }
        }
        paths[pair] = line
        return paths
    }

    // MARK: Help

    var canUndo: Bool { !history.isEmpty && !isSolved }

    mutating func undo() {
        stopDrawing()
        guard canUndo, let step = history.popLast() else { return }
        (paths, moves, lastPair) = (step.paths, step.moves, step.lastPair)
    }

    /// Draws one of the right paths. Ones that are joined the wrong way come last.
    mutating func hint() {
        stopDrawing()
        let wrong = answer.indices.filter { paths[$0] != answer[$0] && paths[$0] != answer[$0].reversed() }
        guard let pair = wrong.first(where: { !isJoined($0) }) ?? wrong.first else { return }
        let before = paths
        paths = Self.paths(paths, with: answer[pair], for: pair)
        hints += 1
        record(before, pair: pair)
    }
}
