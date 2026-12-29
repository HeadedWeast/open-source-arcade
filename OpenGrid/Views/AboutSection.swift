import SwiftUI

struct AboutSection: View {
    // TODO: Replace this placeholder with the real repository.
    private static let sourceCode = URL(string: "https://example.com/open-grid")!

    @ObservedObject private var donations = Donations.shared

    var body: some View {
        Section {
            Text("Open Grid is free and open source, with no ads. Anyone can read the code, suggest changes or make their own version.")
            Link(destination: Self.sourceCode) {
                Label("View on GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
            }
            Button {
                Task { await donations.donate() }
            } label: {
                HStack {
                    Label("Donate", systemImage: "heart")
                    Spacer()
                    if donations.isBusy {
                        ProgressView()
                    } else if let product = donations.product {
                        Text(product.displayPrice)
                    }
                }
            }
            .disabled(donations.isBusy)
        } header: {
            Text("About")
        } footer: {
            if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                Text("Donating is optional and doesn't unlock anything.\nVersion \(version)")
            }
        }
        .task { await donations.load() }
        .alert(title, isPresented: isShowingOutcome) {
            Button("OK") {}
        } message: {
            Text(message)
        }
    }

    private var isShowingOutcome: Binding<Bool> {
        Binding { donations.outcome != nil } set: { if !$0 { donations.outcome = nil } }
    }

    private var title: String {
        switch donations.outcome {
        case .thanks: "Thank You!"
        case .pending: "Waiting for Approval"
        case .unavailable: "Donations Aren't Available"
        case .failed: "Donation Didn't Go Through"
        case nil: ""
        }
    }

    private var message: String {
        switch donations.outcome {
        case .thanks: "Your donation helps keep Open Grid free, with no ads."
        case .pending: "Your donation will go through once it's approved."
        case .unavailable: "The App Store can't be reached, or donations aren't set up yet. Please try again later."
        case .failed: "Something went wrong with the App Store. Please try again later."
        case nil: ""
        }
    }
}
