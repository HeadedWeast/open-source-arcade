import SwiftUI

/// Explains what changing a game's settings does.
struct NewGameNote: View {
    /// The settings that don't start a new game.
    let exceptions: String

    var body: some View {
        Section {
            Label {
                Text("Changes start a new game, unless you undo them before closing. \(exceptions) don't.")
                    .font(.footnote)
            } icon: {
                Image(systemName: "arrow.counterclockwise")
            }
        }
    }
}

extension View {
    /// Warns that a game will restart because its settings were changed, with a button to change
    /// them back. It stays at the bottom of the settings, on every page of them.
    func restartWarning(isShown: Bool, undo: @escaping () -> Void) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            if isShown {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .accessibilityHidden(true)
                    Text("Closing settings will start a new game.")
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button("Undo", action: undo)
                        .font(.subheadline.bold())
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .accessibilityLabel("Undo changes")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.regularMaterial)
                .transition(Motion.isMinimal ? .identity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(Motion.isMinimal ? nil : .easeOut(duration: 0.2), value: isShown)
        .sensoryFeedback(trigger: isShown) { _, isShown in isShown ? .warning : nil }
    }
}

/// Settings that more than one game has.
struct VideoSection: View {
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide

    var body: some View {
        Section {
            Picker("Video", selection: $video) {
                Text("Wide").tag(VideoSpace.wide)
                Text("Vertical, left").tag(VideoSpace.tallLeft)
                Text("Vertical, right").tag(VideoSpace.tallRight)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        } header: {
            Text("Room for a video")
        } footer: {
            Text("Keeps the game clear of a picture-in-picture video at the top of the screen. This is the same in every game.")
        }
    }
}

struct DealStyleSection: View {
    @Binding var style: DealStyle
    /// Explains each style.
    let footer: (DealStyle) -> String

    var body: some View {
        Section {
            Picker("Which pieces you get", selection: $style) {
                Text("Random").tag(DealStyle.random)
                Text("Helpful").tag(DealStyle.helpful)
                Text("Starts Easy").tag(DealStyle.startsEasy)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        } header: {
            Text("Which pieces you get")
        } footer: {
            Text("\(footer(style)) Each style has its own best score.")
        }
    }
}

/// A slider from 0% to 100%.
struct SliderSection: View {
    let title: String
    @Binding var value: Double
    let footer: String

    var body: some View {
        Section {
            HStack(spacing: 12) {
                Slider(value: $value, in: 0...1, step: 0.05) {
                    Text(title)
                }
                Text(value, format: .percent.precision(.fractionLength(0)))
                    .monospacedDigit()
                    .frame(minWidth: 52, alignment: .trailing)
                    .accessibilityHidden(true)
            }
        } header: {
            Text(title)
        } footer: {
            Text(footer)
        }
    }
}
