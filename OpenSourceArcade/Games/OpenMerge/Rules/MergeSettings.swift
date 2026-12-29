/// What the pieces look like. They're round underneath either way.
enum MergeLook: String, CaseIterable, Codable {
    case circles, emoji
}

/// The settings of Open Merge that a config holds.
struct MergeSettings: GameSettings {
    static let gameID = "open-merge"
    static let gameName = "Open Merge"
    /// From a coin to the sun.
    static let defaultEmoji = ["🪙", "🍪", "⚾️", "🍩", "⚽️", "🏀", "🛞", "🌕", "🌎", "🌞"]

    var size = MergeSize.medium
    var style = DealStyle.random
    /// See `MergeWorld`.
    var rigidity = MergeWorld.defaultRigidity
    var bounce = MergeWorld.defaultBounce
    var gravity = MergeWorld.defaultGravity
    var look = MergeLook.circles
    /// One for each level, all different.
    private(set) var emoji = defaultEmoji
    var video = VideoSpace.wide

    var world: MergeWorld {
        MergeWorld(width: size.width, rigidity: rigidity, bounce: bounce, gravity: gravity)
    }

    static var weast: MergeSettings {
        var settings = MergeSettings()
        settings.style = .startsEasy
        settings.video = .tallLeft
        return settings
    }

    /// If another level has this emoji already, the two swap.
    mutating func setEmoji(_ new: String, forLevel level: Int) {
        guard new.isOneEmoji else { return }
        if let other = emoji.firstIndex(of: new) { emoji[other] = emoji[level - 1] }
        emoji[level - 1] = new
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
        emoji = values.choice(.emoji, default: normal.emoji) { (emoji: [String]) in
            emoji.count == MergePiece.levels.count && Set(emoji).count == emoji.count
                && emoji.allSatisfy(\.isOneEmoji)
        }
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
