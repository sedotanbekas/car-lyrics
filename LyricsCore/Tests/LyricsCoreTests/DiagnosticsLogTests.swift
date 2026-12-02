import XCTest
@testable import LyricsCore

final class DiagnosticsLogTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 4_000_000)

    private func entry(_ offset: TimeInterval, _ source: DiagnosticEntry.Source = .widget, _ message: String = "reload timeline") -> DiagnosticEntry {
        DiagnosticEntry(date: start.addingTimeInterval(offset), source: source, message: message)
    }

    func testAppendingUnderLimitKeepsAllEntries() {
        let result = DiagnosticsLog.appending(entry(2), to: [entry(1)], limit: 5)

        XCTAssertEqual(result, [entry(1), entry(2)])
    }

    func testAppendingOverLimitDropsOldestEntries() {
        let result = DiagnosticsLog.appending(entry(3), to: [entry(1), entry(2)], limit: 2)

        XCTAssertEqual(result, [entry(2), entry(3)])
    }

    func testAppendingWithZeroLimitKeepsNothing() {
        XCTAssertTrue(DiagnosticsLog.appending(entry(1), to: [], limit: 0).isEmpty)
    }

    func testAppendingDoesNotMutateInput() {
        let original = [entry(1)]

        _ = DiagnosticsLog.appending(entry(2), to: original, limit: 5)

        XCTAssertEqual(original, [entry(1)])
    }

    func testCountFiltersBySourcePrefixAndTime() {
        let entries = [
            entry(0),
            entry(10),
            entry(20, .app, "reload timeline"),
            entry(30, .widget, "tombol ditekan"),
            entry(40)
        ]

        let count = DiagnosticsLog.count(
            in: entries,
            source: .widget,
            messagePrefix: DiagnosticsLog.widgetReloadPrefix,
            since: start.addingTimeInterval(5)
        )

        XCTAssertEqual(count, 2)
    }

    func testRenderFormatsOneLinePerEntry() {
        let text = DiagnosticsLog.render([entry(0), entry(1, .app, "halo")]) { _ in "T" }

        XCTAssertEqual(text, "T [widget] reload timeline\nT [app] halo")
    }

    func testEntriesRoundTripThroughJSON() throws {
        let entries = [entry(0), entry(1, .app, "halo")]
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let decoded = try decoder.decode([DiagnosticEntry].self, from: encoder.encode(entries))

        XCTAssertEqual(decoded, entries)
    }
}
