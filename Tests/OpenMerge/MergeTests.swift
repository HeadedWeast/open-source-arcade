import Foundation
import Testing
@testable import GameRules

/// Runs until nothing is moving, or for this many seconds.
private func settle(_ game: inout MergeGame, seconds: Double = 5) {
    for _ in 0..<Int(seconds / MergePhysics.step) where !game.isStill { game.step() }
}

private func game(_ pieces: [(level: Int, x: Double, y: Double)]) -> MergeGame {
    var game = MergeGame()
    game.pieces = pieces.enumerated().map { MergePiece(id: $0 + 1, level: $1.level, x: $1.x, y: $1.y) }
    return game
}

@Test func aDroppedPieceLandsOnTheFloorAndStops() {
    var game = MergeGame()
    let level = game.current, next = game.next
    let dropped1 = game.drop(at: 50)
    #expect(dropped1)
    #expect(game.current == next)
    settle(&game)
    #expect(game.isStill)
    #expect(abs(game.pieces[0].y - (MergeWorld().height - MergePiece.radius(ofLevel: level))) < 0.2)
    #expect(game.score == 0)
}

@Test func piecesDropInsideTheWalls() {
    for x in [-50.0, 0, 100, 500] {
        var game = MergeGame()
        game.drop(at: x)
        let piece = game.pieces[0]
        #expect(piece.x - piece.radius >= 0 && piece.x + piece.radius <= MergeWorld().width)
    }
}

@Test func dropsNeedAShortWait() {
    var game = MergeGame()
    let dropped2 = game.drop(at: 20)
    #expect(dropped2)
    let dropped3 = game.drop(at: 80)
    #expect(!dropped3)
    for _ in 0..<Int(MergeGame.timeBetweenDrops / MergePhysics.step) + 2 { game.step() }
    let dropped4 = game.drop(at: 80)
    #expect(dropped4)
}

@Test func matchingPiecesMerge() {
    var game = game([(3, 50, 100), (3, 50, 120)])
    settle(&game)
    #expect(game.pieces.map(\.level) == [4])
    #expect(game.score == 8)
    #expect(game.merges == 1)
}

@Test func differentPiecesDoNot() {
    var game = game([(3, 50, 100), (4, 50, 120)])
    settle(&game)
    #expect(game.pieces.count == 2)
    #expect(game.score == 0)
}

@Test func mergesSetOffMore() {
    var game = game([(4, 50, 118), (3, 50, 95), (3, 50, 80)])
    settle(&game)
    #expect(game.pieces.map(\.level) == [5])
    #expect(game.score == 8 + 16)
}

@Test func twoOfTheBiggestClear() {
    var game = game([(24, 29, 100), (24, 71, 100)])
    settle(&game)
    #expect(game.pieces.isEmpty)
    #expect(game.score == 1 << 24)
}

@Test func tensKeepMerging() {
    var game = game([(10, 29, 100), (10, 71, 100)])
    settle(&game)
    #expect(game.pieces.map(\.level) == [11])
    #expect(game.score == 1024)
}

@Test func everySizeIsBiggerAndFits() {
    let radii = MergePiece.levels.map(MergePiece.radius(ofLevel:))
    #expect(zip(radii, radii.dropFirst()).allSatisfy { $0 < $1 })
    #expect(radii[23] * 2 < MergeSize.small.width - 5)
}

/// Saved settings and shared configs from when there were 10 sizes.
@Test func tenChosenEmojiAreKept() throws {
    let old = ["👑", "🍪", "⚾️", "🍩", "⚽️", "🏀", "🛞", "🌕", "🌎", "🐙"]
    let data = try JSONEncoder().encode(["emoji": old])
    let emoji = try JSONDecoder().decode(MergeSettings.self, from: data).emoji
    #expect(emoji.count == 24)
    #expect(Array(emoji.prefix(10)) == old)
    #expect(Set(emoji).count == 24)
}

@Test func stayingAboveTheLineEndsTheGame() {
    // Standing on each other, right up through the top.
    var game = game([(10, 50, 102), (9, 50, 52), (8, 50, 12)])
    for _ in 0..<Int(4 / MergePhysics.step) { game.step() }
    #expect(game.pieces.count == 3)
    #expect(game.isOver)
    let drops = game.drops
    let dropped5 = game.drop(at: 50)
    #expect(!dropped5)
    #expect(game.drops == drops)
}

@Test func fallingPastTheLineDoesNot() {
    var game = MergeGame()
    game.drop(at: 50)
    settle(&game)
    #expect(!game.isOver)
}

@Test func savedGamesComeBackTheSame() throws {
    var game = MergeGame()
    for x in [20.0, 50, 80] {
        game.drop(at: x)
        for _ in 0..<150 { game.step() }
    }
    let saved = try JSONEncoder().encode(game)
    #expect(try JSONDecoder().decode(MergeGame.self, from: saved) == game)
}

/// Drops pieces at random, in the hardest and softest worlds, and checks that nothing escapes.
@Test(arguments: [(0.0, 1.0), (0.0, 0.15), (0.3, 0.5), (1.0, 1.0), (0.8, 0.15)])
func piecesStayInTheContainer(rigidity: Double, bounce: Double) {
    let world = MergeWorld(rigidity: rigidity, bounce: bounce)
    var game = MergeGame()
    var escaped = 0
    while !game.isOver, game.drops < 40 {
        game.drop(at: .random(in: 0...world.width), in: world)
        for _ in 0..<120 { game.step(in: world) }
        // Squashed pieces lean into the walls, but never by most of their size.
        escaped += game.pieces.filter {
            !($0.x > $0.radius * 0.3 && $0.x < world.width - $0.radius * 0.3
                && $0.y < world.height - $0.radius * 0.3 && $0.angle.isFinite)
        }.count
    }
    #expect(escaped == 0)
    #expect(game.merges > 5)
}

/// Drops one piece, and returns the speed it bounced up at.
private func land(rigidity: Double, bounce: Double) -> Double {
    let world = MergeWorld(rigidity: rigidity, bounce: bounce)
    var game = game([(5, 50, 20)])
    return (0..<480).reduce(0) { speed, _ in
        game.step(in: world)
        return max(speed, -game.pieces[0].dy)
    }
}

/// How many times as wide as it's tall a piece is, once it's settled on the floor.
private func flatness(rigidity: Double) -> Double {
    let world = MergeWorld(rigidity: rigidity)
    var game = game([(7, 50, 100)])
    for _ in 0..<960 { game.step(in: world) }
    let squash = MergeSquash.all(game.pieces, in: world)[0]
    return squash.across / squash.down
}

@Test func softerPiecesSpreadOut() {
    let flat = [0, 0.15, 0.8].map(flatness)
    #expect(flat[0] > 1.4 && flat[0] > flat[1] + 0.2 && flat[1] > flat[2] + 0.1)
}

@Test func liquidKeepsItsVolume() {
    let world = MergeWorld(rigidity: 0)
    var game = game([(8, 30, 105), (7, 72, 105), (5, 30, 70), (3, 70, 75)])
    for _ in 0..<960 { game.step(in: world) }
    #expect(game.pieces.count == 4)
    for piece in game.pieces {
        let skin = piece.skin ?? []
        var area = 0.0
        for i in stride(from: 0, to: skin.count, by: 4) {
            let next = (i + 4) % skin.count
            area += (skin[i] * skin[next + 1] - skin[next] * skin[i + 1]) / 2
        }
        #expect(abs(area / (.pi * piece.radius * piece.radius) - 1) < 0.15)
    }
}

@Test func liquidMergesAndStops() {
    let world = MergeWorld(rigidity: 0)
    var game = game([(4, 40, 110), (4, 60, 110), (2, 90, 120)])
    for _ in 0..<Int(12 / MergePhysics.step) where !game.isStill { game.step(in: world) }
    #expect(game.isStill)
    #expect(game.pieces.map(\.level).sorted() == [2, 5])
}

@Test func piecesCanGoFromLiquidToFirm() {
    var game = game([(6, 40, 100), (5, 70, 100)])
    for _ in 0..<240 { game.step(in: MergeWorld(rigidity: 0)) }
    #expect(game.pieces.allSatisfy { $0.skin != nil })
    for _ in 0..<480 { game.step(in: MergeWorld(rigidity: 1)) }
    #expect(game.pieces.count == 2 && game.pieces.allSatisfy { $0.skin == nil && $0.y < 130 })
}

/// Even the bounciest pieces in the lowest gravity come back down, and only merges remove them.
@Test(arguments: [0.0, 1.0])
func piecesNeverVanish(rigidity: Double) {
    let world = MergeWorld(rigidity: rigidity, bounce: 1, gravity: 0)
    var game = MergeGame()
    var highest = 0.0
    while !game.isOver, game.drops < 30 {
        game.drop(at: .random(in: 0...world.width), in: world)
        for _ in 0..<240 {
            game.step(in: world)
            highest = min(highest, game.pieces.map(\.top).min() ?? 0)
        }
        #expect(game.pieces.count == game.drops - game.merges)
    }
    #expect(highest > -150)
}

/// Liquid slows down before it stops, however lively it is.
@Test(arguments: [0.0, 0.5, 1.0])
func liquidComesToRestSmoothly(gravity: Double) {
    let world = MergeWorld(rigidity: 0, bounce: 1, gravity: gravity)
    var game = game([(8, 20, 100), (7, 60, 100), (6, 85, 60), (5, 40, 50), (4, 15, 45), (3, 70, 40), (2, 50, 35)])
    var before = game
    for step in 0..<Int(40 / MergePhysics.step) where !game.isStill {
        if step % 24 == 0 { before = game }
        game.step(in: world)
    }
    #expect(game.isStill && !game.isOver)
    for piece in game.pieces {
        guard let old = before.pieces.first(where: { $0.id == piece.id }) else { continue }
        #expect(abs(piece.x - old.x) < 0.2 && abs(piece.y - old.y) < 0.2)
    }
}

@Test func gravitySetsHowFastPiecesFall() {
    let times = [0, 0.5, 1].map { gravity in
        var game = game([(3, 50, 10)])
        var steps = 0
        while !game.pieces[0].hasLanded, steps < 5000 {
            game.step(in: MergeWorld(gravity: gravity))
            steps += 1
        }
        return steps
    }
    #expect(times[0] > times[1] * 3 / 2 && times[1] > times[2] * 3 / 2)
}

@Test func bouncyPiecesBounceMore() {
    let speeds = [0, 0.5, 1].map { land(rigidity: 0.8, bounce: $0) }
    #expect(speeds[1] > speeds[0] * 1.5 && speeds[2] > speeds[1] * 1.5)
    #expect(land(rigidity: 0, bounce: 1) > 2 * land(rigidity: 0, bounce: 0))
}

@Test func pressedPiecesAreDrawnFlatter() {
    let world = MergeWorld()
    var piece = MergePiece(id: 1, level: 5, x: 50, y: 0)
    piece.y = world.height - piece.radius
    #expect(MergeSquash.all([piece], in: world) == [MergeSquash.round])
    piece.y += piece.radius / 2
    let squash = MergeSquash.all([piece], in: world)[0]
    #expect(squash.down < 0.8 && squash.across > 1 && squash.y < 0)
    // Its bottom edge is on the floor.
    #expect(abs(piece.y + squash.y + piece.radius * squash.down - world.height) < 0.001)
}

@Test func helpfulPiecesMatchOnesInReach() {
    var game = game([(4, 20, 110), (2, 20, 90), (3, 70, 110)])
    let others = Set([2, 3]).subtracting([game.current])
    #expect(Set(game.helpfulLevels(in: MergeWorld())) == others)
    game.pieces = []
    #expect(game.helpfulLevels(in: MergeWorld()) == [game.current])
}

@Test(arguments: MergeSize.allCases, VideoSpace.allCases)
func theContainerFitsBelowTheVideo(size: MergeSize, video: VideoSpace) {
    let world = MergeWorld(width: size.width)
    for phone in [CGSize(width: 375, height: 647), CGSize(width: 402, height: 778), CGSize(width: 440, height: 860)] {
        let layout = MergeLayout(size: phone, world: world, video: video)
        let share: CGFloat = video.isTall ? 0.54 * 16 / 9 : 9.0 / 16
        #expect(layout.videoSize.height >= phone.width * share - 0.01)
        #expect(layout.containerSize.width + MergeLayout.border * 2 <= phone.width)
        #expect(layout.scale > 1.4)
    }
}

@Test func emojiAreCheckedAndSwap() {
    for good in ["🪙", "⚾️", "☀️", "👍🏽", "👨‍👩‍👧‍👦", "🇨🇦", "1️⃣"] { #expect(good.isOneEmoji) }
    for bad in ["", "a", "1", "🪙🪙", "©", "é"] { #expect(!bad.isOneEmoji) }

    var settings = MergeSettings()
    let (first, last) = (settings.emoji[0], settings.emoji[9])
    settings.setEmoji(last, forLevel: 1)
    #expect(settings.emoji[0] == last && settings.emoji[9] == first)
    settings.setEmoji("🐙", forLevel: 1)
    settings.setEmoji("no", forLevel: 2)
    #expect(settings.emoji[0] == "🐙" && settings.emoji[1] == MergeSettings.defaultEmoji[1])
    #expect(MergeSettings.defaultEmoji.allSatisfy { $0.isOneEmoji })
}

@Test(arguments: [0.0, 0.25, 1.0], [0.1, 0.5, 1.0])
func quickDropsKeepEveryPiece(rigidity: Double, gravity: Double) {
    var settings = MergeSettings()
    settings.rigidity = rigidity
    settings.gravity = gravity
    let world = settings.world
    var game = MergeGame()
    // Taps all over the container, faster than pieces usually drop.
    var taps = (0..<12).map { world.width * [0.2, 0.8, 0.5][$0 % 3] }
    var steps = 0
    while let x = taps.first, steps < 6000 {
        if game.drop(at: x, in: world, quickly: true) { taps.removeFirst() } else { game.step(in: world) }
        steps += 1
    }
    #expect(taps.isEmpty && game.drops == 12)
    for _ in 0..<400 { game.step(in: world) }
    #expect(game.pieces.count + game.merges == 12)
    #expect(game.pieces.allSatisfy { $0.x > 0 && $0.x < world.width && $0.y < world.height && $0.y.isFinite })
}

@Test func quickDropsOnlyWaitForRoom() {
    let world = MergeWorld()
    var game = MergeGame()
    game.drop(at: 10, in: world, quickly: true)
    // The other side is free at once, but the same spot isn't.
    #expect(game.canDrop(near: world.width - 10, in: world, quickly: true))
    #expect(!game.canDrop(near: 10, in: world, quickly: true))
    #expect(!game.canDrop(near: world.width - 10, in: world, quickly: false))
    var steps = 0
    while !game.canDrop(near: 10, in: world, quickly: true), steps < 1000 {
        game.step(in: world)
        steps += 1
    }
    #expect(Double(steps) * MergePhysics.step < MergeGame.timeBetweenDrops)
}

// MARK: Pieces inside each other

/// Whether a soft piece's middle is inside another.
private func isSwallowed(_ piece: MergePiece, by other: MergePiece) -> Bool {
    guard let skin = other.skin else { return false }
    var isInside = false
    var last = skin.count - 4
    for next in stride(from: 0, to: skin.count, by: 4) {
        let (x1, y1, x2, y2) = (skin[last], skin[last + 1], skin[next], skin[next + 1])
        if (y1 > piece.y) != (y2 > piece.y), piece.x < (x2 - x1) * (piece.y - y1) / (y2 - y1) + x1 { isInside.toggle() }
        last = next
    }
    return isInside
}

@Test(arguments: [0, 0.25, 0.45])
func mergingDoesntSwallowTheSmallPieceBetween(rigidity: Double) {
    let world = MergeWorld(rigidity: rigidity, bounce: 0.5, gravity: 0.75)
    let radius = MergePiece.radius(ofLevel: 8), small = MergePiece.radius(ofLevel: 1)
    var game = MergeGame()
    // Two big ones side by side on the floor, about to touch, with a small one under them.
    game.pieces = [
        MergePiece(id: 1, level: 8, x: 50 - radius - 0.5, y: world.height - radius),
        MergePiece(id: 2, level: 8, x: 50 + radius + 0.5, y: world.height - radius),
        MergePiece(id: 3, level: 1, x: 50, y: world.height - small),
    ]
    var covered = 0
    for _ in 0..<240 * 3 {
        game.step(in: world)
        guard let big = game.pieces.first(where: { $0.level == 9 }), let one = game.pieces.first(where: { $0.level == 1 })
        else { continue }
        if isSwallowed(one, by: big) { covered += 1 }
    }
    // A tenth of a second at most, which is too short to notice.
    #expect(covered < 24)
    #expect(game.pieces.map(\.level).sorted() == [1, 9])
}

@Test(arguments: [0, 0.25, 0.45], [-12.0, -4, 0, 7, 14])
func swallowedPiecesGetOut(rigidity: Double, offset: Double) {
    let world = MergeWorld(rigidity: rigidity, bounce: 0.5, gravity: 0.75)
    let radius = MergePiece.radius(ofLevel: 9), small = MergePiece.radius(ofLevel: 4)
    var game = MergeGame()
    game.pieces = [
        MergePiece(id: 1, level: 9, x: 50, y: world.height - radius),
        MergePiece(id: 2, level: 4, x: 50 + offset, y: world.height - small),
    ]
    for _ in 0..<240 { game.step(in: world) }
    #expect(game.pieces.count == 2 && !isSwallowed(game.pieces[1], by: game.pieces[0]))
}

// MARK: Drops that merge

/// Drops a piece on a match that rests on the floor, and returns how far it's knocked sideways in half
/// a second.
private func knock(from offset: Double, in world: MergeWorld) -> Double {
    let radius = MergePiece.radius(ofLevel: 3)
    var game = MergeGame()
    game.pieces = [MergePiece(id: 1, level: 3, x: 50, y: world.height - radius)]
    for _ in 0..<240 { game.step(in: world) }
    game.pieces.append(MergePiece(id: 2, level: 3, x: 50 + offset * radius, y: 14))
    while game.merges == 0, game.pieces[1].y < world.height - radius { game.step(in: world) }
    #expect(game.pieces.map(\.level) == [4])
    let start = game.pieces[0].x
    for _ in 0..<120 { game.step(in: world) }
    return game.pieces[0].x - start
}

@Test(arguments: [0, 0.25, 0.45, 0.8, 1])
func mergedPiecesAreKnockedAwayFromTheHit(rigidity: Double) {
    let world = MergeWorld(rigidity: rigidity, bounce: 0.5, gravity: 0.75)
    for offset in [0.5, 1, 1.6] {
        #expect(knock(from: -offset, in: world) > 3)
        #expect(knock(from: offset, in: world) < -3)
    }
    #expect(abs(knock(from: 0, in: world)) < 1)
}

@Test func mergedPiecesKeepTheForceOfTheDrop() {
    var ball = MergePiece(id: 1, level: 3, x: 50, y: 50)
    ball.dy = 300
    // On top of one that's resting, it carries on down as fast.
    let below = MergePiece(id: 2, level: 3, x: 50, y: 60)
    #expect(MergeGame.speedAfterMerging(ball, below) == (0, 300))
    #expect(MergeGame.speedAfterMerging(below, ball) == (0, 300))
    // Two that meet head on stop each other.
    var up = below
    up.dy = -300
    #expect(MergeGame.speedAfterMerging(ball, up) == (0, 0))
    // It never comes out faster than the hit.
    let beside = MergePiece(id: 3, level: 3, x: 57, y: 57)
    let (dx, dy) = MergeGame.speedAfterMerging(ball, beside)
    #expect(dx > 100 && dy > 100 && dx * dx + dy * dy < 300 * 300)
}
