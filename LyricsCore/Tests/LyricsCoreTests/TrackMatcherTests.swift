import XCTest
@testable import LyricsCore

final class TrackMatcherTests: XCTestCase {
    private let track = TrackInfo(
        id: "spotify-1",
        title: "Langit Malam - Remastered 2011",
        artists: ["Band Kota", "Penyanyi Tamu"],
        album: "Album Pertama",
        duration: 200
    )

    private func candidate(
        id: Int,
        title: String = "Langit Malam",
        artist: String = "Band Kota",
        duration: TimeInterval? = 200,
        synced: String? = "[00:01.00]A",
        plain: String? = "A"
    ) -> LRCLIBTrack {
        LRCLIBTrack(
            id: id,
            trackName: title,
            artistName: artist,
            albumName: "Album Pertama",
            duration: duration,
            instrumental: false,
            plainLyrics: plain,
            syncedLyrics: synced
        )
    }

    func testNormalizeRemovesVersionSuffixFeaturingAndPunctuation() {
        XCTAssertEqual(TrackMatcher.normalize("Langit Malam - Remastered 2011"), "langit malam")
        XCTAssertEqual(TrackMatcher.normalize("Señorita (feat. Seseorang)"), "senorita")
        XCTAssertEqual(TrackMatcher.normalize("Halo, Dunia!"), "halo dunia")
        XCTAssertEqual(TrackMatcher.normalize("Band Kota ft. Tamu"), "band kota")
        XCTAssertEqual(TrackMatcher.normalize("Lagu [Live]"), "lagu")
    }

    func testNormalizeKeepsTitleThatIsEntirelyBracketed() {
        XCTAssertEqual(TrackMatcher.normalize("(Intro)"), "intro")
    }

    func testPrefersSyncedLyricsOverCloserDuration() {
        let plainOnly = candidate(id: 1, duration: 200, synced: nil)
        let synced = candidate(id: 2, duration: 201.5)

        XCTAssertEqual(TrackMatcher.bestMatch(for: track, among: [plainOnly, synced])?.id, 2)
    }

    func testFallsBackToPlainLyricsWhenNoSyncedCandidate() {
        let plainOnly = candidate(id: 1, synced: nil)

        XCTAssertEqual(TrackMatcher.bestMatch(for: track, among: [plainOnly])?.id, 1)
    }

    func testRejectsCandidatesOutsideDurationTolerance() {
        let tooLong = candidate(id: 1, duration: 203)

        XCTAssertNil(TrackMatcher.bestMatch(for: track, among: [tooLong]))
        XCTAssertEqual(TrackMatcher.bestMatch(for: track, among: [tooLong], durationTolerance: 5)?.id, 1)
    }

    func testRejectsCandidateWithoutDuration() {
        XCTAssertNil(TrackMatcher.bestMatch(for: track, among: [candidate(id: 1, duration: nil)]))
    }

    func testRejectsWrongArtist() {
        XCTAssertNil(TrackMatcher.bestMatch(for: track, among: [candidate(id: 1, artist: "Orang Lain")]))
    }

    func testRejectsWrongTitle() {
        XCTAssertNil(TrackMatcher.bestMatch(for: track, among: [candidate(id: 1, title: "Lagu Berbeda")]))
    }

    func testMatchesFeaturedArtist() {
        let match = TrackMatcher.bestMatch(for: track, among: [candidate(id: 7, artist: "Penyanyi Tamu")])

        XCTAssertEqual(match?.id, 7)
    }

    func testPrefersExactTitleOverPartialTitle() {
        let partial = candidate(id: 1, title: "Langit Malam Panjang")
        let exact = candidate(id: 2, title: "Langit Malam")

        XCTAssertEqual(TrackMatcher.bestMatch(for: track, among: [partial, exact])?.id, 2)
    }

    func testPrefersSmallerDurationDifferenceWhenScoresTie() {
        let further = candidate(id: 1, duration: 201.8)
        let closer = candidate(id: 2, duration: 200.3)

        XCTAssertEqual(TrackMatcher.bestMatch(for: track, among: [further, closer])?.id, 2)
    }

    func testReturnsNilForNoCandidates() {
        XCTAssertNil(TrackMatcher.bestMatch(for: track, among: []))
    }

    func testSimilarityScores() {
        XCTAssertEqual(TrackMatcher.similarity("abc", "abc"), 2)
        XCTAssertEqual(TrackMatcher.similarity("abc", "abc def"), 1)
        XCTAssertEqual(TrackMatcher.similarity("def", "abc def"), 1)
        XCTAssertEqual(TrackMatcher.similarity("abc", "xyz"), 0)
        XCTAssertEqual(TrackMatcher.similarity("", "abc"), 0)
    }

    func testSimilarityOnlyMatchesWholeWords() {
        XCTAssertEqual(TrackMatcher.similarity("ed", "edward"), 0)
        XCTAssertEqual(TrackMatcher.similarity("abc", "abcdef"), 0)
    }

    func testShortArtistDoesNotMatchInsideLongerName() {
        let shortArtistTrack = TrackInfo(id: "x", title: "Langit Malam", artists: ["Ed"], album: "", duration: 200)

        XCTAssertNil(TrackMatcher.bestMatch(for: shortArtistTrack, among: [candidate(id: 1, artist: "Edward")]))
    }

    func testTrackWithoutArtistsMatchesOnTitleAndDuration() {
        let localFile = TrackInfo(id: "local:x", title: "Langit Malam", artists: [], album: "", duration: 200)

        XCTAssertEqual(TrackMatcher.bestMatch(for: localFile, among: [candidate(id: 3)])?.id, 3)
    }
}
