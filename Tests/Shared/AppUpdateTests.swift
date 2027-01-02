import Foundation
import Testing
@testable import GameRules

private func lookup(_ version: String, _ system: String = "17.0") -> AppUpdate? {
    AppUpdate(lookup: Data(#"{"resultCount":1,"results":[{"version":"\#(version)","minimumOsVersion":"\#(system)","trackName":"OSA"}]}"#.utf8))
}

@Test func versionsCompareAsNumbers() throws {
    let order = ["0.9", "1", "1.0.1", "1.1", "1.9", "1.10", "2.0"].compactMap(AppVersion.init)
    #expect(order.count == 7 && order == order.sorted())
    #expect(AppVersion("1.0") == AppVersion("1") && AppVersion("1.10") != AppVersion("1.1"))
    for bad in ["", "1.", "1.x", "v2", "1.-1"] { #expect(AppVersion(bad) == nil) }
}

@Test func onlyNewerVersionsThatRunHereCount() throws {
    let update = try #require(lookup("1.2"))
    #expect(update.isUseful(for: "1.1", on: "17.0") && update.isUseful(for: "1.1.5", on: "26.2"))
    #expect(!update.isUseful(for: "1.2", on: "26.2") && !update.isUseful(for: "1.3", on: "26.2"))
    #expect(!update.isUseful(for: "", on: "26.2"))
    #expect(try !#require(lookup("1.2", "18.0")).isUseful(for: "1.1", on: "17.6"))
    #expect(try !#require(lookup("soon")).isUseful(for: "1.1", on: "17.6"))
}

@Test(arguments: ["", "<html>", "{}", #"{"resultCount":0,"results":[]}"#, #"{"results":[{"version":3}]}"#])
func otherPagesAreNoUpdate(page: String) {
    #expect(AppUpdate(lookup: Data(page.utf8)) == nil)
}

@Test func checksAreADayApart() {
    let now = Date(timeIntervalSince1970: 1_000_000_000)
    #expect(AppUpdate.isDue(last: nil, now: now))
    #expect(!AppUpdate.isDue(last: now - 23 * 60 * 60, now: now))
    #expect(AppUpdate.isDue(last: now - 24 * 60 * 60, now: now))
    #expect(AppUpdate.isDue(last: now + 48 * 60 * 60, now: now))
}
