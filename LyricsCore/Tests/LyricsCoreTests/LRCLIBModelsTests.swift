import XCTest
@testable import LyricsCore

/// Bentuk JSON mengikuti respons asli `lrclib.net/api/search` (dicek 2 Des 2026);
/// teks liriknya karangan sendiri supaya repo publik tidak memuat lirik berhak cipta.
final class LRCLIBModelsTests: XCTestCase {
    private let searchJSON = """
    [
      {
        "id": 101,
        "name": "Langit Malam",
        "trackName": "Langit Malam",
        "artistName": "Band Kota",
        "albumName": "Album Pertama",
        "duration": 215.0,
        "instrumental": false,
        "hasWordSync": false,
        "plainLyrics": "Lampu kota menyala\\nJalanan masih basah",
        "syncedLyrics": "[00:01.33] Lampu kota menyala\\n[00:07.27] Jalanan masih basah",
        "lyricsfile": "ignored"
      },
      {
        "id": 102,
        "trackName": "Langit Malam (Live)",
        "artistName": "Band Kota",
        "albumName": null,
        "duration": 230,
        "instrumental": false,
        "plainLyrics": "Lampu kota menyala",
        "syncedLyrics": null
      }
    ]
    """

    func testDecodesSearchResults() throws {
        let tracks = try LRCLIBTrack.decodeList(from: Data(searchJSON.utf8))

        XCTAssertEqual(tracks.count, 2)
        XCTAssertEqual(tracks[0].id, 101)
        XCTAssertEqual(tracks[0].trackName, "Langit Malam")
        XCTAssertEqual(tracks[0].artistName, "Band Kota")
        XCTAssertEqual(tracks[0].albumName, "Album Pertama")
        XCTAssertEqual(tracks[0].duration ?? -1, 215, accuracy: 0.0001)
        XCTAssertTrue(tracks[0].hasSyncedLyrics)
        XCTAssertNil(tracks[1].albumName)
        XCTAssertEqual(tracks[1].duration ?? -1, 230, accuracy: 0.0001)
        XCTAssertFalse(tracks[1].hasSyncedLyrics)
    }

    func testDecodesSingleTrack() throws {
        let json = """
        { "id": 5, "trackName": "T", "artistName": "A", "duration": 10, "instrumental": true,
          "plainLyrics": null, "syncedLyrics": null }
        """

        let track = try LRCLIBTrack.decodeOne(from: Data(json.utf8))

        XCTAssertEqual(track.id, 5)
        XCTAssertEqual(track.lyricsResult, .instrumental)
    }

    func testSyncedLyricsBecomeParsedLines() throws {
        let track = try XCTUnwrap(LRCLIBTrack.decodeList(from: Data(searchJSON.utf8)).first)

        guard case .synced(let lines) = track.lyricsResult else {
            return XCTFail("diharapkan lirik bersinkron, dapat \(track.lyricsResult)")
        }
        XCTAssertEqual(lines.map(\.text), ["Lampu kota menyala", "Jalanan masih basah"])
    }

    func testPlainLyricsWhenSyncedMissing() throws {
        let track = try LRCLIBTrack.decodeList(from: Data(searchJSON.utf8))[1]

        XCTAssertEqual(track.lyricsResult, .plain("Lampu kota menyala"))
    }

    func testSyncedWithoutTimestampsFallsBackToPlain() {
        let track = LRCLIBTrack(
            id: 1, trackName: "T", artistName: "A", albumName: nil, duration: 1,
            instrumental: false, plainLyrics: "teks", syncedLyrics: "[ar:A]\n[ti:T]"
        )

        XCTAssertFalse(track.hasSyncedLyrics)
        XCTAssertEqual(track.lyricsResult, .plain("teks"))
    }

    func testNoLyricsAtAllIsNotFound() {
        let track = LRCLIBTrack(
            id: 1, trackName: "T", artistName: "A", albumName: nil, duration: 1,
            instrumental: false, plainLyrics: "  \n ", syncedLyrics: nil
        )

        XCTAssertEqual(track.lyricsResult, .notFound)
    }

    func testMissingOptionalFieldsUseDefaults() throws {
        let track = try LRCLIBTrack.decodeOne(from: Data(#"{ "id": 9 }"#.utf8))

        XCTAssertEqual(track.trackName, "")
        XCTAssertEqual(track.artistName, "")
        XCTAssertFalse(track.instrumental)
        XCTAssertNil(track.duration)
        XCTAssertEqual(track.lyricsResult, .notFound)
    }

    func testNotFoundErrorBodyFailsToDecodeAsTrack() {
        let body = #"{"message":"Failed to find specified track","name":"TrackNotFound","statusCode":404}"#

        XCTAssertThrowsError(try LRCLIBTrack.decodeOne(from: Data(body.utf8)))
    }
}
