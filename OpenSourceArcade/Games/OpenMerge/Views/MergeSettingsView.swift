import SwiftUI

struct MergeSettingsView: View {
    @ObservedObject var store: MergeStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                NewGameNote(exceptions: "How pieces look, room for a video, animations, vibration and the theme")
                ConfigsSection(settings: $store.config)

                Section {
                    Picker("Pieces", selection: $store.settings.look) {
                        Text("Circles").tag(MergeLook.circles)
                        Text("Emoji").tag(MergeLook.emoji)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    if store.settings.look == .emoji {
                        emojiGrid
                        Button("Reset Emoji") { store.settings.resetEmoji() }
                            .disabled(store.settings.emoji == MergeSettings.defaultEmoji)
                    } else {
                        Picker("Size shown as", selection: $store.settings.mark) {
                            Text("Numbers").tag(MergeMark.numbers)
                            Text("Dots").tag(MergeMark.dots)
                            Text("Nothing").tag(MergeMark.nothing)
                        }
                    }
                } header: {
                    Text("Pieces")
                } footer: {
                    if store.settings.look == .emoji {
                        Text("From smallest to biggest. Tap one to change it. If another size already has that emoji, they swap.")
                    } else {
                        Text("Dots turn into numbers from size 11, as there are too many to count. Choose Emoji to pick your own emoji for each of the \(MergePiece.levels.count) sizes.")
                    }
                }

                SliderSection(
                    title: "Rigidity", value: $store.settings.rigidity,
                    footer: "How firm pieces are. At 0% they flow like liquid, around the middle they're like jelly, and at 100% they hardly give at all."
                )
                SliderSection(
                    title: "Bounciness", value: $store.settings.bounce,
                    footer: "How much pieces bounce off the floor, the walls and each other."
                )
                SliderSection(
                    title: "Gravity", value: $store.settings.gravity,
                    footer: "How quickly pieces fall. At 0% they drift down, and at 100% they slam."
                )

                Section {
                    Picker("Container size", selection: $store.settings.size) {
                        Text("Small").tag(MergeSize.small)
                        Text("Medium").tag(MergeSize.medium)
                        Text("Large").tag(MergeSize.large)
                        Text("Huge").tag(MergeSize.huge)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Container size")
                } footer: {
                    Text("A bigger container fits more pieces. Each size has its own best score.")
                }

                DealStyleSection(style: $store.settings.style) { style in
                    switch style {
                    case .random: "Any of the four smallest sizes can come up."
                    case .helpful: "Mostly pieces that match one you can reach."
                    case .startsEasy: "Helpful at first, then more and more random as you get closer to your best score."
                    }
                }

                VideoSection()
                MotionSection()
                VibrationSection()

                Section("Theme") {
                    ThemePicker()
                        .listRowInsets(EdgeInsets())
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Settings")
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .restartWarning(isShown: store.isRestarting, undo: store.undoChanges)
    }

    private var emojiGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
            ForEach(MergePiece.levels, id: \.self) { level in
                VStack(spacing: 0) {
                    EmojiField(emoji: store.settings.emoji[level - 1], label: "Size \(level)") {
                        store.settings.setEmoji($0, forLevel: level)
                    }
                    .frame(height: 44)
                    Text("\(level)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, 4)
                .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 12))
            }
        }
        .padding(.vertical, 4)
    }
}
