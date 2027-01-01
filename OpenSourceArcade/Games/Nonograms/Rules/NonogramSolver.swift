/// Works out what has to be in a row or column from its numbers, one line at a time. A puzzle
/// that can be finished this way has one answer, and never needs a guess.
enum NonogramSolver {
    /// The lengths of the groups of filled squares in a line, in order.
    static func clues(of line: [Bool]) -> [Int] {
        line.split(separator: false).map(\.count)
    }

    /// Everything that's certain in a line.
    /// - Parameter line: what's known so far. `nil` is a square that could be either.
    /// - Returns: `nil` if the numbers can't fit what's known.
    static func deduce(_ line: [Bool?], clues: [Int]) -> [Bool?]? {
        let count = line.count
        var canFill = Array(repeating: false, count: count)
        var canEmpty = canFill
        // Whether the groups from `clue` on fit in the squares from `start` on.
        var known: [Int: Bool] = [:]

        func fits(_ clue: Int, from start: Int) -> Bool {
            if let answer = known[clue * (count + 2) + start] { return answer }
            var answer = false
            if clue == clues.count {
                if start >= count || !line[start...].contains(true) {
                    answer = true
                    for index in min(start, count)..<count { canEmpty[index] = true }
                }
            } else if start < count {
                if line[start] != true, fits(clue, from: start + 1) {
                    answer = true
                    canEmpty[start] = true
                }
                let end = start + clues[clue]
                if end <= count, !line[start..<end].contains(false), end == count || line[end] != true,
                   fits(clue + 1, from: end + 1) {
                    answer = true
                    for index in start..<end { canFill[index] = true }
                    if end < count { canEmpty[end] = true }
                }
            }
            known[clue * (count + 2) + start] = answer
            return answer
        }

        guard fits(0, from: 0) else { return nil }
        return (0..<count).map { canFill[$0] && canEmpty[$0] ? nil : canFill[$0] }
    }

    /// Goes as far as it can without guessing, in rows and then columns, over and over.
    static func solve(rows: [[Int]], cols: [[Int]]) -> [Bool?] {
        let size = rows.count
        var cells = [Bool?](repeating: nil, count: size * size)
        var isChanged = true
        while isChanged {
            isChanged = false
            for (line, clues) in zip(lines(size: size), rows + cols) {
                let before = line.map { cells[$0] }
                guard let after = deduce(before, clues: clues), after != before else { continue }
                for (cell, value) in zip(line, after) { cells[cell] = value }
                isChanged = true
            }
        }
        return cells
    }

    /// The cells of every row, and then of every column.
    static func lines(size: Int) -> [[Int]] {
        (0..<size).map { row in (0..<size).map { row * size + $0 } }
            + (0..<size).map { col in (0..<size).map { $0 * size + col } }
    }
}
