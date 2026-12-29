/// Places the mines.
enum MinesMaker {
    /// Boards are quick to make and check, so there's time to try a lot of them.
    static let mostTries = 3000

    /// Keeps the first tile and everything around it clear. Without guessing, it makes boards
    /// until one can be finished by logic.
    static func mines(count: Int, size: Int, start: Int, noGuessing: Bool) -> Set<Int> {
        let around = (0..<size * size).map { MinesGame.neighbors(of: $0, size: size) }
        let clear = Set(around[start] + [start])
        let places = (0..<size * size).filter { !clear.contains($0) }
        var best: (mines: Set<Int>, opened: Int) = ([], -1)
        for _ in 0..<(noGuessing ? mostTries : 1) {
            let mines = Set(places.shuffled().prefix(count))
            guard noGuessing else { return mines }
            let opened = MinesSolver.opened(mines: mines, start: start, around: around)
            if opened.count == size * size - count { return mines }
            if opened.count > best.opened { best = (mines, opened.count) }
        }
        // The closest it got.
        return best.mines
    }
}

/// Plays a board the way a careful player would, only making moves that are certain.
enum MinesSolver {
    /// - Parameter around: the neighbors of every tile.
    /// - Returns: the tiles that can be opened without guessing.
    static func opened(mines: Set<Int>, start: Int, around: [[Int]]) -> Set<Int> {
        let total = around.count
        var isMine = [Bool](repeating: false, count: total)
        for mine in mines { isMine[mine] = true }
        let numbers = around.map { tiles in tiles.reduce(0) { $0 + (isMine[$1] ? 1 : 0) } }

        var opened = [Bool](repeating: false, count: total)
        var found = [Bool](repeating: false, count: total)
        var openedCount = 0
        var foundCount = 0

        func open(_ tiles: some Sequence<Int>) {
            var next = Array(tiles)
            while let tile = next.popLast() {
                guard !opened[tile] else { continue }
                opened[tile] = true
                openedCount += 1
                if numbers[tile] == 0 { next += around[tile] }
            }
        }
        func mark(_ tiles: some Sequence<Int>) {
            for tile in tiles where !found[tile] {
                found[tile] = true
                foundCount += 1
            }
        }
        /// The tiles around a number that aren't known yet, and how many of them are mines.
        func unknown(_ tile: Int) -> (tiles: [Int], mines: Int) {
            var tiles: [Int] = []
            var mines = numbers[tile]
            for other in around[tile] where !opened[other] {
                if found[other] { mines -= 1 } else { tiles.append(other) }
            }
            return (tiles, mines)
        }

        open([start])
        while openedCount < total - mines.count {
            let before = (openedCount, foundCount)
            for tile in 0..<total where opened[tile] && numbers[tile] > 0 {
                let a = unknown(tile)
                if a.tiles.isEmpty { continue }
                if a.mines == 0 {
                    open(a.tiles)
                } else if a.mines == a.tiles.count {
                    mark(a.tiles)
                }
            }
            if before != (openedCount, foundCount) { continue }

            // Compare numbers that share tiles. If one needs so many more mines than the other that
            // every tile only it touches must have one, the tiles only the other touches are safe.
            for tile in 0..<total where opened[tile] && numbers[tile] > 0 {
                let a = unknown(tile)
                if a.tiles.isEmpty { continue }
                for other in Set(a.tiles.flatMap { around[$0] }) where other != tile && opened[other] {
                    let b = unknown(other)
                    let onlyA = a.tiles.filter { !b.tiles.contains($0) }
                    guard a.mines - b.mines == onlyA.count else { continue }
                    let onlyB = b.tiles.filter { !a.tiles.contains($0) }
                    if onlyA.isEmpty && onlyB.isEmpty { continue }
                    mark(onlyA)
                    open(onlyB)
                    break
                }
                if before != (openedCount, foundCount) { break }
            }
            if before != (openedCount, foundCount) { continue }

            // Once every mine is found, the rest are safe.
            guard foundCount == mines.count else { break }
            open((0..<total).filter { !found[$0] })
        }
        return Set((0..<total).filter { opened[$0] })
    }
}
