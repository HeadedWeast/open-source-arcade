/// Something in the lot that drives straight ahead, and never turns.
struct Vehicle: Codable, Equatable {
    enum Heading: Int, Codable, CaseIterable {
        case up, right, down, left

        /// One square ahead.
        var step: (row: Int, col: Int) {
            switch self {
            case .up: (-1, 0)
            case .right: (0, 1)
            case .down: (1, 0)
            case .left: (0, -1)
            }
        }
    }

    /// Vans, and buses.
    static let lengths = [2, 3]

    /// The square at the front.
    let row: Int
    let col: Int
    let heading: Heading
    let length: Int
    var color: Int

    /// Everyone who gets on has the same color as the vehicle.
    var seats: Int { length * 2 }

    /// From front to back.
    func cells(size: Int) -> [Int] {
        (0..<length).map { (row - heading.step.row * $0) * size + col - heading.step.col * $0 }
    }

    /// Every square from the front to the edge of the lot, starting with the closest.
    func path(size: Int) -> [Int] {
        var path: [Int] = []
        var (row, col) = (row + heading.step.row, col + heading.step.col)
        while (0..<size).contains(row), (0..<size).contains(col) {
            path.append(row * size + col)
            (row, col) = (row + heading.step.row, col + heading.step.col)
        }
        return path
    }
}
