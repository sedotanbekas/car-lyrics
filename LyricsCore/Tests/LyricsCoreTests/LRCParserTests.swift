import XCTest
@testable import LyricsCore

final class LRCParserTests: XCTestCase {
    func testParsesTimestampedLinesAndTrimsText() {
        let lines = LRCParser.parse("[00:01.33] Lampu kota menyala\n[00:07.27] Jalanan masih basah")

        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(lines[0].time, 1.33, accuracy: 0.0001)
        XCTAssertEqual(lines[0].text, "Lampu kota menyala")
        XCTAssertEqual(lines[1].time, 7.27, accuracy: 0.0001)
        XCTAssertEqual(lines[1].text, "Jalanan masih basah")
    }

    func testParsesMinutesAndMilliseconds() {
        let lines = LRCParser.parse("[01:02.345]Satu")

        XCTAssertEqual(lines.first?.time ?? -1, 62.345, accuracy: 0.0001)
    }

    func testParsesTimestampWithoutFraction() {
        let lines = LRCParser.parse("[00:05]Dua")

        XCTAssertEqual(lines.first?.time ?? -1, 5, accuracy: 0.0001)
    }

    func testParsesColonSeparatedHundredths() {
        let lines = LRCParser.parse("[00:05:50]Tiga")

        XCTAssertEqual(lines.first?.time ?? -1, 5.5, accuracy: 0.0001)
    }

    func testExpandsMultipleTimestampsOnOneLineAndSortsByTime() {
        let lines = LRCParser.parse("[00:10.00][00:20.00]Reff\n[00:15.00]Bait")

        XCTAssertEqual(lines.map(\.text), ["Reff", "Bait", "Reff"])
        XCTAssertEqual(lines.map(\.time), [10, 15, 20])
    }

    func testIgnoresMetadataAndUntaggedLines() {
        let source = "[ar:Seseorang]\n[ti:Judul]\n[length: 03:20]\nteks tanpa waktu\n[00:01.00]Halo"

        let lines = LRCParser.parse(source)

        XCTAssertEqual(lines, [LyricLine(time: 1, text: "Halo")])
    }

    func testPositiveOffsetMakesLyricsAppearEarlier() {
        let lines = LRCParser.parse("[offset:+500]\n[00:02.00]A")

        XCTAssertEqual(lines.first?.time ?? -1, 1.5, accuracy: 0.0001)
    }

    func testNegativeOffsetMakesLyricsAppearLater() {
        let lines = LRCParser.parse("[offset:-500]\n[00:02.00]A")

        XCTAssertEqual(lines.first?.time ?? -1, 2.5, accuracy: 0.0001)
    }

    func testOffsetDeclaredAfterLyricsStillApplies() {
        let lines = LRCParser.parse("[00:02.00]A\n[offset:1000]")

        XCTAssertEqual(lines.first?.time ?? -1, 1, accuracy: 0.0001)
    }

    func testOffsetNeverProducesNegativeTimes() {
        let lines = LRCParser.parse("[offset:3000]\n[00:01.00]A")

        XCTAssertEqual(lines.first?.time ?? -1, 0, accuracy: 0.0001)
    }

    func testKeepsEmptyTimestampedLinesAsGaps() {
        let lines = LRCParser.parse("[00:01.00]A\n[00:03.00]\n[00:05.00]B")

        XCTAssertEqual(lines.map(\.text), ["A", "", "B"])
    }

    func testHandlesWindowsLineEndings() {
        let lines = LRCParser.parse("[00:01.00]A\r\n[00:02.00]B\r\n")

        XCTAssertEqual(lines.map(\.text), ["A", "B"])
    }

    func testStripsWordLevelTimestamps() {
        let lines = LRCParser.parse("[00:01.00]<00:01.00> Halo <00:01.50> dunia")

        XCTAssertEqual(lines.first?.text, "Halo dunia")
    }

    func testKeepsNonASCIIText() {
        let text = "Aku cinta kamu — 사랑해 ♪ ñ"

        let lines = LRCParser.parse("[00:01.00]\(text)")

        XCTAssertEqual(lines.first?.text, text)
    }

    func testRejectsOutOfRangeAndNonNumericTimestamps() {
        XCTAssertTrue(LRCParser.parse("[00:75.00]x").isEmpty)
        XCTAssertTrue(LRCParser.parse("[aa:bb]x").isEmpty)
        XCTAssertTrue(LRCParser.parse("[:10.00]x").isEmpty)
        XCTAssertTrue(LRCParser.parse("[00:10.00:99:1]x").isEmpty)
    }

    func testTreatsBracketAfterTimestampAsText() {
        let lines = LRCParser.parse("[00:01.00][Reff] La la")

        XCTAssertEqual(lines.first?.text, "[Reff] La la")
    }

    func testKeepsSourceOrderForEqualTimestamps() {
        let lines = LRCParser.parse("[00:01.00]A\n[00:01.00]B")

        XCTAssertEqual(lines.map(\.text), ["A", "B"])
    }

    func testEmptyInputProducesNoLines() {
        XCTAssertTrue(LRCParser.parse("").isEmpty)
    }

    func testUnclosedBracketIsIgnored() {
        XCTAssertTrue(LRCParser.parse("[00:01.00 tanpa penutup").isEmpty)
    }
}
