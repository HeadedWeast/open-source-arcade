import SwiftUI

struct ThemePicker: View {
    @AppStorage(Theme.settingKey) private var themeID = Theme.automaticID

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    option(id: Theme.automaticID, name: "Automatic") {
                        HStack(spacing: 0) {
                            ThemeSwatch(theme: .light)
                            ThemeSwatch(theme: .dark)
                        }
                    }
                    ForEach(Theme.all) { theme in
                        option(id: theme.id, name: theme.name) { ThemeSwatch(theme: theme) }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .onAppear { proxy.scrollTo(themeID, anchor: .center) }
        }
    }

    private func option(id: String, name: String, @ViewBuilder swatch: () -> some View) -> some View {
        let isSelected = themeID == id
        return Button { themeID = id } label: {
            VStack(spacing: 8) {
                swatch()
                    .frame(width: 76, height: 76)
                    .clipShape(.rect(cornerRadius: 14))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(.primary.opacity(0.15))
                    }
                    .padding(4)
                    .overlay {
                        RoundedRectangle(cornerRadius: 18)
                            .strokeBorder(.primary, lineWidth: isSelected ? 2.5 : 0)
                    }
                Text(name)
                    .font(.caption)
                    .fontWeight(isSelected ? .bold : .regular)
                    .multilineTextAlignment(.center)
            }
            .frame(width: 84)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .id(id)
    }
}

/// A tiny board that shows off a theme's colors and blocks.
private struct ThemeSwatch: View {
    let theme: Theme

    var body: some View {
        // Block colors by position, with `nil` as an empty cell.
        let cells: [[Int?]] = [[5, nil, 6], [5, 0, nil], [3, 2, 4]]
        ZStack {
            theme.background
            VStack(spacing: 0) {
                ForEach(cells.indices, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(cells[row].indices, id: \.self) { col in
                            if let color = cells[row][col] {
                                BlockView(color: theme.block(color), size: 19)
                            } else {
                                CellShape(color: theme.emptyCell, size: 19)
                            }
                        }
                    }
                }
            }
            .fixedSize()
        }
        .frame(minWidth: 0, maxWidth: .infinity)
        .clipped()
        .environment(\.theme, theme)
    }
}
