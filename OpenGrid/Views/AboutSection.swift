import SwiftUI

/// Where the links in Settings go.
enum ProjectLinks {
    // TODO: Replace these placeholders before sharing the app.
    static let sourceCode = URL(string: "https://example.com/open-grid")!
    /// Set this to `nil` to hide the donate link.
    static let donate: URL? = URL(string: "https://example.com/donate")
}

struct AboutSection: View {
    var body: some View {
        Section {
            Text("Open Grid is free and open source, with no ads. Anyone can read the code, suggest changes or make their own version.")
            Link(destination: ProjectLinks.sourceCode) {
                Label("View on GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
            }
            if let donate = ProjectLinks.donate {
                Link(destination: donate) {
                    Label("Donate", systemImage: "heart")
                }
            }
        } header: {
            Text("About")
        } footer: {
            if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                Text("Version \(version)")
            }
        }
    }
}
