import SwiftUI

/// Looks for a newer version on the App Store, at most once a day.
///
/// It asks Apple's public lookup page, which needs no server or account of ours. Nothing about
/// the player is sent.
@MainActor
final class UpdateChecker: ObservableObject {
    /// Whether the player wants to hear about updates.
    static let settingKey = "checksForUpdates"
    private static let lastKey = "update-lastCheck"
    private static let versionKey = "update-version"
    private static let hiddenKey = "update-hidden"
    private static let page = URL(string: "https://itunes.apple.com/lookup?id=6853874050")!

    /// The version to tell the player about.
    @Published private(set) var version: String?

    private let defaults: UserDefaults
    private var isChecking = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        refresh()
    }

    static var current: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    func check() async {
        refresh()
        guard defaults.object(forKey: Self.settingKey) as? Bool ?? true, !isChecking,
              AppUpdate.isDue(last: defaults.object(forKey: Self.lastKey) as? Date, now: .now) else { return }
        isChecking = true
        defer { isChecking = false }
        let request = URLRequest(url: Self.page, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        // Without internet, it tries again the next time the app opens.
        guard let (data, _) = try? await URLSession.shared.data(for: request), let update = AppUpdate(lookup: data) else { return }
        defaults.set(Date.now, forKey: Self.lastKey)
        let isUseful = update.isUseful(for: Self.current, on: UIDevice.current.systemVersion)
        defaults.set(isUseful ? update.version : nil, forKey: Self.versionKey)
        refresh()
    }

    /// Doesn't mention this version again.
    func hide() {
        defaults.set(version, forKey: Self.hiddenKey)
        refresh()
    }

    /// Shows what the last check found, unless it's been installed or hidden since.
    private func refresh() {
        let found = defaults.string(forKey: Self.versionKey)
        let isNew = found.flatMap(AppVersion.init).flatMap { new in AppVersion(Self.current).map { new > $0 } } ?? false
        let isWanted = defaults.object(forKey: Self.settingKey) as? Bool ?? true
        version = isNew && isWanted && found != defaults.string(forKey: Self.hiddenKey) ? found : nil
    }
}

/// A line on the home screen that opens the App Store.
struct UpdateNotice: View {
    let version: String
    let hide: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 4) {
            Link(destination: AboutSection.appStore) {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.title2)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Update available").font(.headline)
                        Text("Get version \(version) on the App Store")
                            .font(.subheadline)
                            .foregroundStyle(theme.text.opacity(0.8))
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            Button(action: hide) {
                Image(systemName: "xmark")
                    .font(.subheadline.bold())
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Hide")
        }
        .padding(.leading, 16)
        .padding(.trailing, 6)
        .padding(.vertical, 8)
        .background(theme.board, in: .rect(cornerRadius: 20))
    }
}

struct UpdateSection: View {
    @AppStorage(UpdateChecker.settingKey) private var isOn = true

    var body: some View {
        Section {
            Toggle("Check for Updates", isOn: $isOn)
        } footer: {
            Text("Asks the App Store once a day if there's a new version, and tells you on the home screen.")
        }
    }
}
