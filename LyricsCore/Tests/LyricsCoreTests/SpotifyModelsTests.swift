import XCTest
@testable import LyricsCore

final class SpotifyModelsTests: XCTestCase {
    private let receivedAt = Date(timeIntervalSince1970: 2_000_000)

    private func decode(_ json: String) throws -> SpotifyCurrentlyPlaying {
        try SpotifyCurrentlyPlaying.decode(from: Data(json.utf8))
    }

    private let playingTrackJSON = """
    {
      "timestamp": 1764000000000,
      "context": null,
      "progress_ms": 42000,
      "is_playing": true,
      "currently_playing_type": "track",
      "actions": { "disallows": { "resuming": true } },
      "item": {
        "type": "track",
        "id": "4uLU6hMCjMI75M1A2tKUQC",
        "name": "Langit Malam",
        "duration_ms": 215000,
        "is_local": false,
        "album": { "name": "Album Pertama", "id": "alb1" },
        "artists": [ { "name": "Band Kota", "id": "a1" }, { "name": "Penyanyi Tamu", "id": "a2" } ]
      }
    }
    """

    func testDecodesPlayingTrackIntoSnapshotWithLatencyCorrection() throws {
        let response = try decode(playingTrackJSON)

        let snapshot = try XCTUnwrap(PlaybackSnapshot(spotify: response, receivedAt: receivedAt, roundTrip: 0.2))

        XCTAssertEqual(snapshot.track, TrackInfo(
            id: "4uLU6hMCjMI75M1A2tKUQC",
            title: "Langit Malam",
            artists: ["Band Kota", "Penyanyi Tamu"],
            album: "Album Pertama",
            duration: 215
        ))
        XCTAssertEqual(snapshot.progress, 42.1, accuracy: 0.0001)
        XCTAssertTrue(snapshot.isPlaying)
        XCTAssertEqual(snapshot.capturedAt, receivedAt)
        XCTAssertEqual(snapshot.track.primaryArtist, "Band Kota")
    }

    func testPausedTrackHasNoLatencyCorrection() throws {
        let json = playingTrackJSON.replacingOccurrences(of: "\"is_playing\": true", with: "\"is_playing\": false")

        let snapshot = try XCTUnwrap(PlaybackSnapshot(spotify: try decode(json), receivedAt: receivedAt, roundTrip: 0.5))

        XCTAssertEqual(snapshot.progress, 42, accuracy: 0.0001)
        XCTAssertFalse(snapshot.isPlaying)
    }

    func testProgressIsClampedToDuration() throws {
        let json = playingTrackJSON.replacingOccurrences(of: "\"progress_ms\": 42000", with: "\"progress_ms\": 999000")

        let snapshot = try XCTUnwrap(PlaybackSnapshot(spotify: try decode(json), receivedAt: receivedAt, roundTrip: 0))

        XCTAssertEqual(snapshot.progress, 215, accuracy: 0.0001)
    }

    func testEpisodeIsNotTreatedAsTrack() throws {
        let json = """
        { "progress_ms": 1000, "is_playing": true, "currently_playing_type": "episode",
          "item": { "type": "episode", "id": "ep1", "name": "Podcast", "duration_ms": 600000 } }
        """

        XCTAssertNil(PlaybackSnapshot(spotify: try decode(json), receivedAt: receivedAt, roundTrip: 0))
    }

    func testAdWithoutItemProducesNoSnapshot() throws {
        let json = """
        { "progress_ms": 1000, "is_playing": true, "currently_playing_type": "ad", "item": null }
        """

        XCTAssertNil(PlaybackSnapshot(spotify: try decode(json), receivedAt: receivedAt, roundTrip: 0))
    }

    func testLocalFileWithoutIdGetsStableSyntheticId() throws {
        let json = """
        { "progress_ms": 0, "is_playing": true, "currently_playing_type": "track",
          "item": { "id": null, "name": "Rekaman", "duration_ms": 1000, "is_local": true,
                    "album": { "name": "" }, "artists": [ { "name": "Saya" } ] } }
        """

        let snapshot = try XCTUnwrap(PlaybackSnapshot(spotify: try decode(json), receivedAt: receivedAt, roundTrip: 0))

        XCTAssertEqual(snapshot.track.id, "local:Rekaman|Saya")
    }

    func testTrackWithoutDurationProducesNoSnapshot() throws {
        let json = """
        { "is_playing": true, "currently_playing_type": "track", "item": { "id": "x", "name": "Tanpa durasi" } }
        """

        XCTAssertNil(PlaybackSnapshot(spotify: try decode(json), receivedAt: receivedAt, roundTrip: 0))
    }

    func testMinimalPayloadDefaultsToNotPlaying() throws {
        let response = try decode("{}")

        XCTAssertFalse(response.isPlaying)
        XCTAssertNil(response.item)
        XCTAssertNil(response.progressMs)
    }

    func testInvalidJSONThrows() {
        XCTAssertThrowsError(try decode("bukan json"))
    }
}

final class PlaybackSnapshotTests: XCTestCase {
    private let capturedAt = Date(timeIntervalSince1970: 3_000_000)
    private let track = TrackInfo(id: "t", title: "T", artists: [], album: "", duration: 100)

    func testPositionAdvancesWhilePlaying() {
        let snapshot = PlaybackSnapshot(track: track, progress: 10, isPlaying: true, capturedAt: capturedAt)

        XCTAssertEqual(snapshot.position(at: capturedAt.addingTimeInterval(5)), 15, accuracy: 0.0001)
    }

    func testPositionIsClampedToDuration() {
        let snapshot = PlaybackSnapshot(track: track, progress: 95, isPlaying: true, capturedAt: capturedAt)

        XCTAssertEqual(snapshot.position(at: capturedAt.addingTimeInterval(60)), 100, accuracy: 0.0001)
    }

    func testPositionIgnoresClockGoingBackwards() {
        let snapshot = PlaybackSnapshot(track: track, progress: 10, isPlaying: true, capturedAt: capturedAt)

        XCTAssertEqual(snapshot.position(at: capturedAt.addingTimeInterval(-5)), 10, accuracy: 0.0001)
    }

    func testPositionStaysWhilePaused() {
        let snapshot = PlaybackSnapshot(track: track, progress: 10, isPlaying: false, capturedAt: capturedAt)

        XCTAssertEqual(snapshot.position(at: capturedAt.addingTimeInterval(30)), 10, accuracy: 0.0001)
    }

    func testEstimatedEndDate() {
        let playing = PlaybackSnapshot(track: track, progress: 40, isPlaying: true, capturedAt: capturedAt)
        let paused = PlaybackSnapshot(track: track, progress: 40, isPlaying: false, capturedAt: capturedAt)

        XCTAssertEqual(playing.estimatedEndDate, capturedAt.addingTimeInterval(60))
        XCTAssertNil(paused.estimatedEndDate)
    }

    func testLyricsResultRoundTripsThroughCodable() throws {
        let results: [LyricsResult] = [
            .synced([LyricLine(time: 1, text: "A")]),
            .plain("teks"),
            .instrumental,
            .notFound
        ]

        let data = try JSONEncoder().encode(results)
        let decoded = try JSONDecoder().decode([LyricsResult].self, from: data)

        XCTAssertEqual(decoded, results)
    }
}
