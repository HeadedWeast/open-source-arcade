import SwiftUI

struct AboutSection: View {
    private static let sourceCode = URL(string: "https://github.com/HeadedWeast/open-source-arcade")!
    private static let appStore = URL(string: "https://apps.apple.com/app/id6853874050")!
    private static let review = URL(string: "https://apps.apple.com/app/id6853874050?action=write-review")!

    @ObservedObject private var tipJar = TipJar.shared

    var body: some View {
        Section {
            Text("OSA stands for Open Source Arcade. It's free and open source, with no ads. Anyone can read the code, suggest changes, add a game or make their own version.")
            ShareLink(item: Self.appStore) {
                Label("Share OSA", systemImage: "square.and.arrow.up")
            }
            Link(destination: Self.sourceCode) {
                Label("View on GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
            }
            NavigationLink {
                PageView(page: .support)
            } label: {
                Label("Support", systemImage: "questionmark.circle")
            }
            NavigationLink {
                PageView(page: .privacy)
            } label: {
                Label("Privacy Policy", systemImage: "hand.raised")
            }
            Button {
                Task { await tipJar.leaveTip() }
            } label: {
                HStack {
                    Label("Leave a Tip", systemImage: "heart")
                    Spacer()
                    if tipJar.isBusy {
                        ProgressView()
                    } else if let product = tipJar.product {
                        Text(product.displayPrice)
                    }
                }
            }
            .disabled(tipJar.isBusy)
            Link(destination: Self.review) {
                Label("Leave a Review", systemImage: "star")
            }
        } header: {
            Text("About")
        } footer: {
            if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                Text("Tips are optional and don't unlock anything.\nVersion \(version)")
            }
        }
        .task { await tipJar.load() }
        .alert(title, isPresented: isShowingOutcome) {
            Button("OK") {}
        } message: {
            Text(message)
        }
    }

    private var isShowingOutcome: Binding<Bool> {
        Binding { tipJar.outcome != nil } set: { if !$0 { tipJar.outcome = nil } }
    }

    private var title: String {
        switch tipJar.outcome {
        case .thanks: "Thank You!"
        case .pending: "Waiting for Approval"
        case .unavailable: "Tips Aren't Available"
        case .failed: "Tip Didn't Go Through"
        case nil: ""
        }
    }

    private var message: String {
        switch tipJar.outcome {
        case .thanks: "Your tip helps keep OSA free, with no ads."
        case .pending: "Your tip will go through once it's approved."
        case .unavailable: "The App Store can't be reached, or tips aren't set up yet. Please try again later."
        case .failed: "Something went wrong with the App Store. Please try again later."
        case nil: ""
        }
    }
}
