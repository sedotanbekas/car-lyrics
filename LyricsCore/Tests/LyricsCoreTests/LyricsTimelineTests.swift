import XCTest
@testable import LyricsCore

final class LyricsTimelineTests: XCTestCase {
    private let lines = [
        LyricLine(time: 1, text: "A"),
        LyricLine(time: 3, text: "B"),
        LyricLine(time: 5, text: "C")
    ]
    private let now = Date(timeIntervalSince1970: 1_000_000)

    func testInitSortsLinesByTime() {
        let timeline = LyricsTimeline(lines: [lines[2], lines[0], lines[1]])

        XCTAssertEqual(timeline.lines, lines)
    }

    func testLineIndexBeforeFirstLineIsNil() {
        XCTAssertNil(LyricsTimeline(lines: lines).lineIndex(at: 0.5))
    }

    func testLineIndexAtExactBoundaries() {
        let timeline = LyricsTimeline(lines: lines)

        XCTAssertEqual(timeline.lineIndex(at: 1), 0)
        XCTAssertEqual(timeline.lineIndex(at: 2.999), 0)
        XCTAssertEqual(timeline.lineIndex(at: 3), 1)
        XCTAssertEqual(timeline.lineIndex(at: 100), 2)
    }

    func testLineIndexOnEmptyTimelineIsNil() {
        XCTAssertNil(LyricsTimeline(lines: []).lineIndex(at: 10))
    }

    func testFrameAtPositionShowsCurrentAndNextLine() {
        let frame = LyricsTimeline(lines: lines).frame(at: 3.5, date: now)

        XCTAssertEqual(frame, LyricsFrame(date: now, index: 1, current: "B", next: "C"))
    }

    func testFramesFromMiddleOfSongScheduleUpcomingLines() {
        let frames = LyricsTimeline(lines: lines).frames(from: 2, now: now, maxCount: 10)

        XCTAssertEqual(frames, [
            LyricsFrame(date: now, index: 0, current: "A", next: "B"),
            LyricsFrame(date: now.addingTimeInterval(1), index: 1, current: "B", next: "C"),
            LyricsFrame(date: now.addingTimeInterval(3), index: 2, current: "C", next: nil)
        ])
    }

    func testFramesBeforeFirstLineStartWithEmptyFrame() {
        let frames = LyricsTimeline(lines: lines).frames(from: 0.5, now: now, maxCount: 2)

        XCTAssertEqual(frames, [
            LyricsFrame(date: now, index: nil, current: nil, next: "A"),
            LyricsFrame(date: now.addingTimeInterval(0.5), index: 0, current: "A", next: "B")
        ])
    }

    func testFramesAfterLastLineReturnOnlyCurrentFrame() {
        let frames = LyricsTimeline(lines: lines).frames(from: 60, now: now, maxCount: 10)

        XCTAssertEqual(frames, [LyricsFrame(date: now, index: 2, current: "C", next: nil)])
    }

    func testFramesRespectMaxCount() {
        let timeline = LyricsTimeline(lines: lines)

        XCTAssertEqual(timeline.frames(from: 0, now: now, maxCount: 2).count, 2)
        XCTAssertTrue(timeline.frames(from: 0, now: now, maxCount: 0).isEmpty)
    }

    func testFramesStopAtTrackDuration() {
        let frames = LyricsTimeline(lines: lines).frames(from: 0, now: now, trackDuration: 4, maxCount: 10)

        XCTAssertEqual(frames.map(\.index), [nil, 0, 1])
    }

    func testFramesForEmptyTimeline() {
        let frames = LyricsTimeline(lines: []).frames(from: 0, now: now, maxCount: 10)

        XCTAssertEqual(frames, [LyricsFrame(date: now, index: nil, current: nil, next: nil)])
    }
}
