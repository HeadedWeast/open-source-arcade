import Foundation

/// A version such as 1.10, which comes after 1.9.
struct AppVersion: Comparable {
    private let parts: [Int]

    /// `nil` if it isn't numbers with dots between them.
    init?(_ text: String) {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard !parts.contains(where: { $0 == nil || $0! < 0 }) else { return nil }
        // 1.0 and 1 are the same.
        self.parts = Array(parts.compactMap { $0 }.reversed().drop { $0 == 0 }.reversed())
    }

    static func < (one: Self, two: Self) -> Bool { one.parts.lexicographicallyPrecedes(two.parts) }
}

/// The version on the App Store, from Apple's public lookup page.
struct AppUpdate: Equatable {
    /// Checks are at least this far apart, in seconds.
    static let wait: TimeInterval = 24 * 60 * 60

    let version: String
    /// The oldest iOS that it runs on.
    let system: String

    /// `nil` if the app isn't there, or the page isn't what it should be.
    init?(lookup: Data) {
        struct Page: Decodable {
            struct App: Decodable { let version: String, minimumOsVersion: String }
            let results: [App]
        }
        guard let app = (try? JSONDecoder().decode(Page.self, from: lookup))?.results.first else { return nil }
        version = app.version
        system = app.minimumOsVersion
    }

    /// Whether it's newer than the version that's here, and this iPhone can run it.
    func isUseful(for current: String, on system: String) -> Bool {
        guard let new = AppVersion(version), let old = AppVersion(current),
              let needed = AppVersion(self.system), let here = AppVersion(system) else { return false }
        return new > old && here >= needed
    }

    /// Whether to look again. A clock that was turned back doesn't stop it for good.
    static func isDue(last: Date?, now: Date) -> Bool {
        guard let last else { return true }
        return abs(now.timeIntervalSince(last)) >= wait
    }
}
