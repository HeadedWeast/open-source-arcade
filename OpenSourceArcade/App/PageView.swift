import SwiftUI

/// Shows one of the Markdown files in `Pages`. The App Store listing links to the same
/// files on GitHub, so the app and the web always match.
struct PageView: View {
    enum Page: String {
        case privacy = "Privacy"
        case support = "Support"
    }

    let page: Page

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(Self.paragraphs(of: page).enumerated()), id: \.offset) { _, paragraph in
                    if paragraph.hasPrefix("# ") {
                        Text(paragraph.dropFirst(2))
                            .font(.title.bold())
                            .accessibilityAddTraits(.isHeader)
                    } else if paragraph.hasPrefix("### ") {
                        Text(paragraph.dropFirst(4))
                            .font(.headline)
                            .padding(.top, 4)
                            .accessibilityAddTraits(.isHeader)
                    } else if paragraph.hasPrefix("## ") {
                        Text(paragraph.dropFirst(3))
                            .font(.title3.bold())
                            .padding(.top, 12)
                            .accessibilityAddTraits(.isHeader)
                    } else {
                        Text(LocalizedStringKey(paragraph)) // Reads links and bold text.
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
    }

    static func paragraphs(of page: Page) -> [String] {
        guard let url = Bundle.main.url(forResource: page.rawValue, withExtension: "md"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}
