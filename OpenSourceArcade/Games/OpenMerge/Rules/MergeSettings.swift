/// What the pieces look like. They're round underneath either way.
enum MergeLook: String, CaseIterable, Codable {
    case circles, emoji
}

/// What circles show to tell you their size.
enum MergeMark: String, CaseIterable, Codable {
    case dots, numbers, nothing

    /// There are too many dots to count above 10, so those are numbers too.
    func isNumber(forLevel level: Int) -> Bool { self == .numbers || self == .dots && level > 10 }
}

/// The settings of Merge that a config holds.
struct MergeSettings: GameSettings {
    static let gameID = "open-merge"
    static let gameName = "Merge"
    /// From a coin to the sun, and then anything goes.
    static let defaultEmoji = [
        "🪙", "🍪", "⚾️", "🍩", "⚽️", "🏀", "🛞", "🌕", "🌎", "🌞",
        "⭐️", "🌟", "🪐", "💥", "🌀", "🔮", "👾", "👽", "🤖", "🦄", "🐲", "😎", "🤯", "👑",
    ]

    var size = MergeSize.medium
    var style = DealStyle.random
    /// See `MergeWorld`.
    var rigidity = MergeWorld.defaultRigidity
    var bounce = MergeWorld.defaultBounce
    var gravity = MergeWorld.defaultGravity
    var look = MergeLook.circles
    var mark = MergeMark.dots
    /// One for each level, all different.
    private(set) var emoji = defaultEmoji
    var video = VideoSpace.wide

    var world: MergeWorld {
        MergeWorld(width: size.width, rigidity: rigidity, bounce: bounce, gravity: gravity)
    }

    /// Whether a game is the same with either of these. How it looks doesn't matter.
    func playsLike(_ other: MergeSettings) -> Bool {
        world == other.world && style == other.style
    }

    static var weast: MergeSettings {
        var settings = MergeSettings()
        settings.rigidity = 0.45
        settings.bounce = 0.5
        settings.gravity = 0.75
        settings.mark = .numbers
        return settings
    }

    /// If another level has this emoji already, the two swap.
    mutating func setEmoji(_ new: String, forLevel level: Int) {
        guard new.isOneEmoji else { return }
        if let other = emoji.firstIndex(of: new) { emoji[other] = emoji[level - 1] }
        emoji[level - 1] = new
    }

    /// Settings from when there were only 10 levels get the usual emoji for the rest.
    private static func filled(_ emoji: [String]) -> [String] {
        var emoji = emoji
        for level in MergePiece.levels.dropFirst(emoji.count) {
            // One that's already used is swapped for any that isn't.
            let usual = defaultEmoji[level - 1]
            emoji.append(emoji.contains(usual) ? defaultEmoji.first { !emoji.contains($0) } ?? usual : usual)
        }
        return emoji
    }

    mutating func resetEmoji() { emoji = Self.defaultEmoji }
}

extension MergeSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let normal = MergeSettings()
        size = values.choice(.size, default: normal.size)
        style = values.choice(.style, default: normal.style)
        rigidity = values.choice(.rigidity, default: normal.rigidity) { (0...1).contains($0) }
        bounce = values.choice(.bounce, default: normal.bounce) { (0...1).contains($0) }
        gravity = values.choice(.gravity, default: normal.gravity) { (0...1).contains($0) }
        look = values.choice(.look, default: normal.look)
        mark = values.choice(.mark, default: normal.mark)
        let chosen = values.choice(.emoji, default: normal.emoji) { (emoji: [String]) in
            (10...MergePiece.levels.count).contains(emoji.count) && Set(emoji).count == emoji.count
                && emoji.allSatisfy(\.isOneEmoji)
        }
        emoji = Self.filled(chosen)
        video = values.choice(.video, default: normal.video)
    }
}

extension String {
    var isOneEmoji: Bool {
        // The longest emoji, such as families, are made of about ten parts.
        guard count == 1, unicodeScalars.count <= 16, let first = unicodeScalars.first else { return false }
        // Digits and symbols like © only count when they're marked to be shown as emoji.
        return first.properties.isEmojiPresentation || first.properties.isEmoji
            && unicodeScalars.contains { $0 == "\u{FE0F}" || $0.properties.isEmojiModifier }
    }
}
