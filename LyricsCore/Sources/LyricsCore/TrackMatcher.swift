import Foundation

/// Memilih hasil LRCLIB yang paling cocok dengan lagu yang sedang diputar.
///
/// Aturan: durasi harus dalam toleransi, judul dan artis harus cocok (sama, atau salah satu
/// memuat yang lain sebagai kata utuh, setelah dinormalisasi). Lagu tanpa artis (mis. file lokal)
/// cukup cocok judulnya. Urutan prioritas: punya lirik bersinkron, skor kecocokan, selisih durasi.
public enum TrackMatcher {
    public static let defaultDurationTolerance: TimeInterval = 2

    public static func bestMatch(
        for track: TrackInfo,
        among candidates: [LRCLIBTrack],
        durationTolerance: TimeInterval = defaultDurationTolerance
    ) -> LRCLIBTrack? {
        let title = normalize(track.title)
        let artists = track.artists.map(normalize).filter { !$0.isEmpty }

        let scored = candidates.compactMap { candidate -> ScoredCandidate? in
            guard let duration = candidate.duration else { return nil }
            let durationDifference = abs(duration - track.duration)
            guard durationDifference <= durationTolerance else { return nil }

            let titleScore = similarity(title, normalize(candidate.trackName))
            let candidateArtist = normalize(candidate.artistName)
            let artistScore = artists.map { similarity($0, candidateArtist) }.max() ?? 0
            guard titleScore > 0, artists.isEmpty || artistScore > 0 else { return nil }

            return ScoredCandidate(
                candidate: candidate,
                hasSynced: candidate.hasSyncedLyrics,
                score: titleScore + artistScore,
                durationDifference: durationDifference
            )
        }

        return scored.min(by: ScoredCandidate.ranksBefore)?.candidate
    }

    /// 2 = sama persis, 1 = salah satu memuat yang lain sebagai kata utuh, 0 = tidak cocok.
    /// Input harus sudah dinormalisasi (kata dipisah satu spasi).
    static func similarity(_ lhs: String, _ rhs: String) -> Int {
        guard !lhs.isEmpty, !rhs.isEmpty else { return 0 }
        if lhs == rhs { return 2 }
        let paddedLeft = " \(lhs) "
        let paddedRight = " \(rhs) "
        return (paddedLeft.contains(paddedRight) || paddedRight.contains(paddedLeft)) ? 1 : 0
    }

    /// Huruf kecil tanpa diakritik, tanpa bagian dalam kurung, tanpa akhiran " - Remastered"
    /// atau "feat.", lalu hanya huruf/angka dipisah satu spasi.
    public static func normalize(_ text: String) -> String {
        var value = text
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased()

        let withoutBrackets = removeBracketed(value)
        if !withoutBrackets.trimmingCharacters(in: .whitespaces).isEmpty {
            value = withoutBrackets
        }

        for marker in [" - ", " feat. ", " feat ", " ft. ", " featuring "] {
            if let range = value.range(of: marker) {
                value = String(value[..<range.lowerBound])
            }
        }

        let mapped = value.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) ? Character($0) : " " }
        return String(mapped).split(separator: " ").joined(separator: " ")
    }

    private static func removeBracketed(_ text: String) -> String {
        var depth = 0
        var result = ""
        for character in text {
            switch character {
            case "(", "[":
                depth += 1
            case ")", "]":
                depth = max(0, depth - 1)
            default:
                if depth == 0 { result.append(character) }
            }
        }
        return result
    }

    private struct ScoredCandidate {
        let candidate: LRCLIBTrack
        let hasSynced: Bool
        let score: Int
        let durationDifference: TimeInterval

        static func ranksBefore(_ lhs: ScoredCandidate, _ rhs: ScoredCandidate) -> Bool {
            if lhs.hasSynced != rhs.hasSynced { return lhs.hasSynced }
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            return lhs.durationDifference < rhs.durationDifference
        }
    }
}
