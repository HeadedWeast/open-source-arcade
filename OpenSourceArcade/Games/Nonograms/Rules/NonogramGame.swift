import Foundation

/// A hidden picture. The numbers beside each row and column are the lengths of its groups of
/// filled squares.
struct NonogramGame: Equatable {
    enum Mark: String, Codable {
        case filled
        /// The player's note that a square stays empty.
        case crossed
    }

    /// One square of a stroke, and what was there before.
    private struct Change: Codable, Equatable {
        let cell: Int
        let old: Mark?
    }

    /// A finger dragging along a row or column.
    private struct Stroke: Equatable {
        let start: Int
        var last: Int
        /// Only squares that had the same mark as the first one change, so others are safe.
        let from: Mark?
        let to: Mark?
        /// `nil` until the finger leaves the first square.
        var isAcross: Bool?
        var changes: [Change] = []
    }

    let picture: NonogramPicture
    let rowClues: [[Int]]
    let colClues: [[Int]]
    private(set) var marks: [Mark?]
    private(set) var hints = 0
    /// Each stroke or hint, with the latest last.
    private var history: [[Change]] = []
    private var stroke: Stroke?

    init(_ picture: NonogramPicture) {
        self.picture = picture
        let clues = NonogramSolver.lines(size: picture.size).map { line in
            NonogramSolver.clues(of: line.map { picture.cells[$0] })
        }
        rowClues = Array(clues.prefix(picture.size))
        colClues = Array(clues.suffix(picture.size))
        marks = Array(repeating: nil, count: picture.cells.count)
    }

    var size: Int { picture.size }

    /// The same game, with a new name for its picture.
    func renamed(_ name: String) -> NonogramGame {
        var game = NonogramGame(NonogramPicture(id: picture.id, name: name, size: size, cells: picture.cells))
        game.marks = marks
        game.hints = hints
        game.history = history
        return game
    }

    // MARK: Looking

    /// There's only one way to match all the numbers, so this is the same as checking them.
    var isSolved: Bool { marks.map { $0 == .filled } == picture.cells }

    var isStarted: Bool { marks.contains { $0 != nil } }

    /// Whether the filled squares match the numbers, for each row and then each column.
    var finishedLines: [Bool] {
        zip(NonogramSolver.lines(size: size), rowClues + colClues).map { line, clues in
            NonogramSolver.clues(of: line.map { marks[$0] == .filled }) == clues
        }
    }

    private func isWrong(_ cell: Int) -> Bool {
        marks[cell] != nil && (marks[cell] == .filled) != picture.cells[cell]
    }

    // MARK: Marking

    /// Starts marking squares. Starting on one that already has the mark takes it off instead.
    mutating func startStroke(at cell: Int, with mark: Mark) {
        endStroke()
        guard !isSolved, marks.indices.contains(cell) else { return }
        let old = marks[cell]
        stroke = Stroke(start: cell, last: cell, from: old, to: old == mark ? nil : mark)
        change(cell)
    }

    /// Marks the squares on the way to another one. A stroke stays in the row or column it
    /// starts along, so that it doesn't slip into the next one.
    mutating func moveStroke(to target: Int) {
        guard let current = stroke, marks.indices.contains(target) else { return }
        let down = target / size - current.start / size, right = target % size - current.start % size
        let isAcross = current.isAcross ?? (abs(right) >= abs(down))
        let end = isAcross
            ? current.start / size * size + target % size
            : target / size * size + current.start % size
        guard end != current.last else { return }
        stroke?.isAcross = isAcross
        let step = (isAcross ? 1 : size) * (end - current.last).signum()
        for cell in stride(from: current.last + step, through: end, by: step) { change(cell) }
        stroke?.last = end
    }

    mutating func endStroke() {
        if let stroke, !stroke.changes.isEmpty { history.append(stroke.changes) }
        stroke = nil
    }

    private mutating func change(_ cell: Int) {
        guard let current = stroke, marks[cell] == current.from, current.from != current.to else { return }
        stroke?.changes.append(Change(cell: cell, old: marks[cell]))
        marks[cell] = current.to
    }

    // MARK: Help

    var canUndo: Bool { !history.isEmpty && !isSolved }

    mutating func undo() {
        endStroke()
        guard canUndo, let last = history.popLast() else { return }
        for change in last.reversed() { marks[change.cell] = change.old }
    }

    /// Takes away every wrong mark. If there are none, it marks what's certain in the row or
    /// column that gives away the most.
    mutating func hint() {
        endStroke()
        guard !isSolved else { return }
        var changes: [(cell: Int, mark: Mark?)] = marks.indices.filter(isWrong).map { ($0, nil) }
        if changes.isEmpty {
            let found = zip(NonogramSolver.lines(size: size), rowClues + colClues).map { line, clues in
                let known = line.map { cell in marks[cell].map { $0 == .filled } }
                let certain = NonogramSolver.deduce(known, clues: clues) ?? known
                return zip(line, certain).compactMap { cell, isFilled in
                    marks[cell] == nil ? isFilled.map { (cell: cell, mark: $0 ? Mark.filled : .crossed) } : nil
                }
            }
            func worth(_ line: [(cell: Int, mark: Mark)]) -> (Int, Int) {
                (line.filter { $0.mark == .filled }.count, line.count)
            }
            changes = found.max { worth($0) < worth($1) }?.map { ($0.cell, $0.mark) } ?? []
        }
        guard !changes.isEmpty else { return }
        history.append(changes.map { Change(cell: $0.cell, old: marks[$0.cell]) })
        for change in changes { marks[change.cell] = change.mark }
        hints += 1
    }
}

extension NonogramGame: Codable {
    private enum CodingKeys: CodingKey { case name, marks, hints, history, drawing }

    /// The picture is saved as its name if it comes with the app, and has to still be there.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let name = try values.decode(String.self, forKey: .name)
        let marks = try values.decode([Mark?].self, forKey: .marks)
        let drawing = try values.decodeIfPresent(NonogramDrawing.self, forKey: .drawing)
        guard let picture = drawing?.picture ?? NonogramPicture.all.first(where: { $0.id == name }), marks.count == picture.cells.count else {
            throw DecodingError.dataCorruptedError(forKey: .name, in: values, debugDescription: "Unknown picture")
        }
        self.init(picture)
        self.marks = marks
        hints = try values.decode(Int.self, forKey: .hints)
        history = try values.decode([[Change]].self, forKey: .history)
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(picture.id, forKey: .name)
        if let id = UUID(uuidString: picture.id) {
            let drawing = NonogramDrawing(id: id, name: picture.name, size: picture.size, cells: picture.cells)
            try values.encode(drawing, forKey: .drawing)
        }
        try values.encode(marks, forKey: .marks)
        try values.encode(hints, forKey: .hints)
        try values.encode(history, forKey: .history)
    }
}
