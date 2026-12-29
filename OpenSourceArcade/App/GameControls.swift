import SwiftUI

/// The parts that look the same in every game.
struct IconButton: View {
    let icon: String
    let label: String
    let action: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title3.bold())
                .frame(width: 44, height: 44)
                .background(theme.board, in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct ScoreView: View {
    let score: Int
    var label = "Score"
    let caption: String
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 4) {
            Text(score, format: .number)
                .font(.system(size: 72, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .accessibilityLabel("\(label) \(score)")
            Text(caption)
                .font(.headline)
                .foregroundStyle(theme.text.opacity(0.7))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }
}

extension ScoreView {
    init(score: Int, best: Int) {
        self.init(score: score, caption: "Best \(best)")
    }
}

/// Shown over a finished board, and small enough that the board can be seen around it.
struct ResultCard: View {
    let title: String
    let message: String
    let button: String
    let action: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 10) {
            Text(title).font(.system(.title2, design: .rounded).bold())
            Text(message).font(.subheadline)
            Button(action: action) {
                Text(button)
                    .font(.headline)
                    .foregroundStyle(theme.background)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .background(theme.text, in: .capsule)
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background(theme.background.opacity(0.95), in: .rect(cornerRadius: 24))
        .transition(Motion.isMinimal
            ? .identity
            // Leaves a moment to see how the board ended.
            : .scale(scale: 0.8).combined(with: .opacity).animation(.easeOut(duration: 0.25).delay(0.6)))
    }
}

struct GameOverView: View {
    let score: Int
    /// Kept clear at the top, for a video.
    let topSpace: CGFloat
    /// Takes back the last move, in games that can.
    var undo: (() -> Void)?
    let playAgain: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 16) {
            Text("Game Over").font(.system(.largeTitle, design: .rounded).bold())
            Text("You scored \(score)").font(.title3)
            Button(action: playAgain) {
                Text("Play Again")
                    .font(.headline)
                    .foregroundStyle(theme.background)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .background(theme.text, in: .capsule)
            }
            .buttonStyle(.plain)
            if let undo {
                Button("Undo Last Move", action: undo)
                    .font(.headline)
                    .buttonStyle(.plain)
                    .padding(8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, topSpace)
        .background(theme.background.opacity(0.85).ignoresSafeArea())
        .transition(.opacity)
    }
}
