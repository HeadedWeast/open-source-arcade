import SwiftUI

struct Theme: Identifiable, Equatable {
    /// Saved in the player's settings, so don't change it once released.
    let id: String
    let name: String
    let isDark: Bool
    let blockStyle: BlockStyle
    let background: Color
    let board: Color
    let emptyCell: Color
    let text: Color
    /// `Shape.color` is an index into this list.
    private(set) var blocks: [Color]

    func block(_ index: Int) -> Color { blocks[index % blocks.count] }

    init(
        id: String, name: String, isDark: Bool, blockStyle: BlockStyle,
        background: UInt32, board: UInt32, emptyCell: UInt32, text: UInt32, blocks: [UInt32]
    ) {
        self.id = id
        self.name = name
        self.isDark = isDark
        self.blockStyle = blockStyle
        self.background = Color(hex: background)
        self.board = Color(hex: board)
        self.emptyCell = Color(hex: emptyCell)
        self.text = Color(hex: text)
        self.blocks = blocks.map(Color.init(hex:))
    }
}

/// What color pieces are in the Dark theme. The rest of it stays the same.
enum DarkColors: String, CaseIterable {
    static let settingKey = "darkColors"
    static let normal = DarkColors.muted

    case grey, muted, full

    var name: String {
        switch self {
        case .grey: "Grey"
        case .muted: "Muted"
        case .full: "Full Color"
        }
    }
}

extension Theme {
    /// The setting that follows the phone's light or dark appearance.
    static let automaticID = "automatic"
    static let settingKey = "theme"

    /// Every theme in the picker. Add your own here.
    static let all = [
        light, dark, black, nord, dracula, catppuccin, gruvbox, solarizedLight, solarizedDark,
    ]

    /// The theme with this ID, or `nil` for automatic.
    static func fixed(id: String) -> Theme? { all.first { $0.id == id } }

    /// Whether its pieces are all grey, so that color can't tell them apart.
    var isGrey: Bool { id == Theme.dark.id && blocks == Theme.dark.blocks }

    /// The same theme, with the player's choice of colors if it's Dark.
    func with(_ colors: DarkColors) -> Theme {
        guard id == Theme.dark.id else { return self }
        var theme = self
        switch colors {
        case .grey: break
        case .muted: theme.blocks = Theme.mutedBlocks
        case .full: theme.blocks = Theme.light.blocks
        }
        return theme
    }

    /// Light's colors, darkened to about as dim as Dark's greys.
    private static let mutedBlocks: [Color] = [
        0x7D5E1C, 0x24627F, 0x83353F, 0x266247, 0x8A4B22, 0x3B4F91, 0x654285,
    ].map(Color.init(hex:))

    static let light = Theme(
        id: "light", name: "Light", isDark: false, blockStyle: .keycap,
        background: 0xF4F5FA, board: 0xD9DDEA, emptyCell: 0xEEF0F7, text: 0x1B1F33,
        blocks: [0xD99000, 0x1E9BD7, 0xE0475B, 0x22A06B, 0xEB7424, 0x4C6FE7, 0x9A5BE0]
    )
    /// Kept dim, so the screen gives off as little light as possible. These are its greys. See
    /// `DarkColors` for the others.
    static let dark = Theme(
        id: "dark", name: "Dark", isDark: true, blockStyle: .soft,
        background: 0x000000, board: 0x0C0C0C, emptyCell: 0x181818, text: 0xB0B0B0,
        blocks: [0x5E5E5E, 0x4A4A4A, 0x545454, 0x444444, 0x5A5A5A, 0x4E4E4E, 0x646464]
    )
    static let black = Theme(
        id: "black", name: "Black", isDark: true, blockStyle: .neon,
        background: 0x000000, board: 0x101012, emptyCell: 0x222226, text: 0xFFFFFF,
        blocks: [0xFFD60A, 0x64D2FF, 0xFF453A, 0x30D158, 0xFF9F0A, 0x4C8DFF, 0xBF5AF2]
    )
    static let nord = Theme(
        id: "nord", name: "Nord", isDark: true, blockStyle: .ice,
        background: 0x2E3440, board: 0x3B4252, emptyCell: 0x434C5E, text: 0xECEFF4,
        blocks: [0xEBCB8B, 0x88C0D0, 0xBF616A, 0xA3BE8C, 0xD08770, 0x81A1C1, 0xB48EAD]
    )
    static let dracula = Theme(
        id: "dracula", name: "Dracula", isDark: true, blockStyle: .gem,
        background: 0x282A36, board: 0x343746, emptyCell: 0x44475A, text: 0xF8F8F2,
        blocks: [0xF1FA8C, 0x8BE9FD, 0xFF5555, 0x50FA7B, 0xFFB86C, 0xFF79C6, 0xBD93F9]
    )
    static let catppuccin = Theme(
        id: "catppuccin", name: "Catppuccin", isDark: true, blockStyle: .bubble,
        background: 0x1E1E2E, board: 0x181825, emptyCell: 0x313244, text: 0xCDD6F4,
        blocks: [0xF9E2AF, 0x89DCEB, 0xF38BA8, 0xA6E3A1, 0xFAB387, 0x89B4FA, 0xCBA6F7]
    )
    static let gruvbox = Theme(
        id: "gruvbox", name: "Gruvbox", isDark: true, blockStyle: .pixel,
        background: 0x282828, board: 0x3C3836, emptyCell: 0x504945, text: 0xEBDBB2,
        blocks: [0xFABD2F, 0x8EC07C, 0xFB4934, 0xB8BB26, 0xFE8019, 0x83A598, 0xD3869B]
    )
    static let solarizedLight = Theme(
        id: "solarized-light", name: "Solarized Light", isDark: false, blockStyle: .stud,
        background: 0xFDF6E3, board: 0xE4DCC4, emptyCell: 0xF7F0DC, text: 0x073642,
        blocks: [0xB58900, 0x2AA198, 0xDC322F, 0x859900, 0xCB4B16, 0x268BD2, 0xD33682]
    )
    static let solarizedDark = Theme(
        id: "solarized-dark", name: "Solarized Dark", isDark: true, blockStyle: .stud,
        background: 0x002B36, board: 0x073642, emptyCell: 0x124652, text: 0xEEE8D5,
        blocks: [0xB58900, 0x2AA198, 0xDC322F, 0x859900, 0xCB4B16, 0x268BD2, 0xD33682]
    )
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = Theme.dark
}

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

extension Color {
    /// Easier to read on a dark tile or card.
    var lighter: Color {
        let color = resolve(in: EnvironmentValues())
        func lift(_ part: Float) -> Double { Double(part + (1 - part) * 0.35) }
        return Color(red: lift(color.red), green: lift(color.green), blue: lift(color.blue))
    }
}
