import StoreKit

/// An optional tip, bought through the App Store. It doesn't unlock anything.
///
/// The price is set in App Store Connect, so it can change without updating the app.
/// `OpenSourceArcade.storekit` is a stand-in for testing, and Xcode uses it when you press Run.
@MainActor
final class TipJar: ObservableObject {
    enum Outcome: Equatable {
        case thanks, pending, unavailable, failed
    }

    static let shared = TipJar()
    /// Must match a consumable in-app purchase in App Store Connect.
    static let productID = "com.opensourcearcade.app.tip"

    @Published private(set) var product: Product?
    @Published private(set) var isBusy = false
    /// What to tell the player. `nil` when there's nothing to say.
    @Published var outcome: Outcome?

    /// Finishes tips that complete later, such as ones a parent has to approve.
    /// Runs for as long as the app does.
    func finishLateTips() async {
        for await result in StoreKit.Transaction.updates {
            if case .verified(let transaction) = result { await transaction.finish() }
        }
    }

    func load() async {
        guard product == nil else { return }
        product = try? await Product.products(for: [Self.productID]).first
    }

    func leaveTip() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }

        await load()
        guard let product else {
            outcome = .unavailable
            return
        }
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                outcome = .thanks
            case .success(.unverified): outcome = .failed
            case .pending: outcome = .pending
            case .userCancelled: break
            @unknown default: break
            }
        } catch StoreKitError.userCancelled {
            // Changing your mind isn't an error.
        } catch {
            outcome = .failed
        }
    }
}
