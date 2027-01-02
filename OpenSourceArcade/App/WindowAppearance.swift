import SwiftUI
import UIKit

/// Sets the whole window to light or dark, or follows the phone when `isDark` is `nil`.
///
/// SwiftUI's `preferredColorScheme` can get stuck on the old setting when it
/// goes back to `nil`, so this sets the window's style directly.
struct WindowAppearance: UIViewRepresentable {
    let isDark: Bool?

    func makeUIView(context: Context) -> StyleView { StyleView() }

    func updateUIView(_ view: StyleView, context: Context) {
        view.style = isDark.map { $0 ? .dark : .light } ?? .unspecified
    }

    final class StyleView: UIView {
        var style: UIUserInterfaceStyle = .unspecified {
            didSet {
                // A screen that's on its way out mustn't change it back.
                if style != oldValue { window?.overrideUserInterfaceStyle = style }
            }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            window?.overrideUserInterfaceStyle = style
        }
    }
}
