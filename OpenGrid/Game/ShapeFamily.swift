/// A shape in every direction it can face, and the grids it suits.
struct ShapeFamily {
    let name: String
    /// The smallest grid that deals this shape.
    let minimumGridSize: Int
    let shape: Shape
    /// Every distinct rotation and mirror image. Players can't turn shapes,
    /// so each of these is dealt separately.
    let orientations: [Shape]

    init(_ name: String, from minimumGridSize: Int, color: Int, _ rows: [String]) {
        self.name = name
        self.minimumGridSize = minimumGridSize
        shape = Shape(rows, color: color)
        orientations = shape.orientations
    }

    /// Every shape in the game. Add your own here, up to five blocks long.
    /// Keep the single block on every grid: it always fits an empty cell, so
    /// there's always something playable to deal.
    static let all: [ShapeFamily] = [
        ShapeFamily("Single", from: 0, color: 0, ["#"]),
        ShapeFamily("Line of 2", from: 0, color: 0, ["##"]),
        ShapeFamily("Line of 3", from: 0, color: 1, ["###"]),
        ShapeFamily("Line of 4", from: 0, color: 1, ["####"]),
        ShapeFamily("Small square", from: 0, color: 3, ["##", "##"]),
        ShapeFamily("Small corner", from: 0, color: 4, ["#.", "##"]),
        ShapeFamily("L", from: 0, color: 5, ["#..", "###"]),
        ShapeFamily("T", from: 0, color: 6, ["###", ".#."]),
        ShapeFamily("Zigzag", from: 0, color: 2, ["##.", ".##"]),

        ShapeFamily("Line of 5", from: 8, color: 2, ["#####"]),
        ShapeFamily("Rectangle", from: 8, color: 3, ["###", "###"]),
        ShapeFamily("Big corner", from: 8, color: 4, ["#..", "#..", "###"]),

        ShapeFamily("Big square", from: 9, color: 3, ["###", "###", "###"]),

        ShapeFamily("Plus", from: 10, color: 0, [".#.", "###", ".#."]),
        ShapeFamily("U", from: 10, color: 1, ["#.#", "###"]),
        ShapeFamily("Long L", from: 10, color: 5, ["#...", "####"]),

        ShapeFamily("Big T", from: 11, color: 6, ["###", ".#.", ".#."]),
        ShapeFamily("Long rectangle", from: 11, color: 2, ["####", "####"]),
    ]

    /// Small grids get small shapes, and bigger grids add bigger ones.
    static func recommended(forGridSize size: Int) -> [ShapeFamily] {
        all.filter { $0.minimumGridSize <= size }
    }
}
