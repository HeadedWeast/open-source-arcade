import SwiftUI
import UIKit

/// Shows an emoji, and opens the emoji keyboard to change it.
struct EmojiField: UIViewRepresentable {
    let emoji: String
    let label: String
    let pick: (String) -> Void

    final class Field: UITextField {
        override var textInputMode: UITextInputMode? {
            UITextInputMode.activeInputModes.first { $0.primaryLanguage == "emoji" } ?? super.textInputMode
        }
        // There's nothing to move around in or select.
        override func caretRect(for position: UITextPosition) -> CGRect { .zero }
        override func selectionRects(for range: UITextRange) -> [UITextSelectionRect] { [] }
        override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool { false }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var pick: (String) -> Void = { _ in }

        func textField(_ field: UITextField, shouldChangeCharactersIn range: NSRange, replacementString text: String) -> Bool {
            if let emoji = text.last.map(String.init), emoji.isOneEmoji {
                pick(emoji)
                field.resignFirstResponder()
            }
            return false
        }

        func textFieldShouldReturn(_ field: UITextField) -> Bool {
            field.resignFirstResponder()
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> Field {
        let field = Field()
        field.font = .systemFont(ofSize: 32)
        field.textAlignment = .center
        field.returnKeyType = .done
        field.delegate = context.coordinator
        return field
    }

    /// Takes the space it's given, rather than what the text field would like.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: Field, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions(by: CGSize(width: 44, height: 44))
    }

    func updateUIView(_ field: Field, context: Context) {
        context.coordinator.pick = pick
        if field.text != emoji { field.text = emoji }
        field.accessibilityLabel = label
    }
}
