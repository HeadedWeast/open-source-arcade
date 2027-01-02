/// A car that only slides along its own row or column.
struct EscapeCar: Codable, Equatable {
    let isVertical: Bool
    /// The row it's in, or the column if it's vertical.
    let lane: Int
    let length: Int
    let color: Int

    /// The squares it covers, when it starts this far along its lane.
    func cells(at place: Int, size: Int) -> [Int] {
        (place..<place + length).map { isVertical ? $0 * size + lane : lane * size + $0 }
    }
}

/// A lot full of cars, with one way out. The first car has to get there.
struct EscapePuzzle: Codable, Equatable {
    enum Exit: Int, Codable, CaseIterable {
        case top, right, bottom, left

        var isVertical: Bool { self == .top || self == .bottom }
        /// Whether it's where the lane ends, instead of where it starts.
        var isAtEnd: Bool { self == .right || self == .bottom }
    }

    let size: Int
    /// The one that has to get out comes first. It's the only one in its lane, which leads to the exit.
    let sliders: [EscapeCar]
    let exit: Exit
    /// How far along its lane each car starts.
    let start: [Int]
    /// The fewest moves that solve it.
    let fewest: Int

    /// Where the first car has to get to.
    var goal: Int { exit.isAtEnd ? size - sliders[0].length : 0 }
}
