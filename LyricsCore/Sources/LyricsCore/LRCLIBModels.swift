import Foundation

/// Satu lagu dari API LRCLIB (`/api/get` atau elemen dari `/api/search`).
public struct LRCLIBTrack: Decodable, Equatable, Sendable {
    public let id: Int
    public let trackName: String
    public let artistName: String
    public let albumName: String?
    public let duration: TimeInterval?
    public let instrumental: Bool
    public let plainLyrics: String?
    public let syncedLyrics: String?

    public init(
        id: Int,
        trackName: String,
        artistName: String,
        albumName: String?,
        duration: TimeInterval?,
        instrumental: Bool,
        plainLyrics: String?,
        syncedLyrics: String?
    ) {
        self.id = id
        self.trackName = trackName
        self.artistName = artistName
        self.albumName = albumName
        self.duration = duration
        self.instrumental = instrumental
        self.plainLyrics = plainLyrics
        self.syncedLyrics = syncedLyrics
    }

    private enum CodingKeys: String, CodingKey {
        case id, trackName, artistName, albumName, duration, instrumental, plainLyrics, syncedLyrics
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        trackName = try container.decodeIfPresent(String.self, forKey: .trackName) ?? ""
        artistName = try container.decodeIfPresent(String.self, forKey: .artistName) ?? ""
        albumName = try container.decodeIfPresent(String.self, forKey: .albumName)
        duration = try container.decodeIfPresent(TimeInterval.self, forKey: .duration)
        instrumental = try container.decodeIfPresent(Bool.self, forKey: .instrumental) ?? false
        plainLyrics = try container.decodeIfPresent(String.self, forKey: .plainLyrics)
        syncedLyrics = try container.decodeIfPresent(String.self, forKey: .syncedLyrics)
    }

    public static func decodeOne(from data: Data) throws -> LRCLIBTrack {
        try JSONDecoder().decode(LRCLIBTrack.self, from: data)
    }

    public static func decodeList(from data: Data) throws -> [LRCLIBTrack] {
        try JSONDecoder().decode([LRCLIBTrack].self, from: data)
    }

    /// `true` kalau `syncedLyrics` berisi minimal satu baris bertimestamp.
    public var hasSyncedLyrics: Bool {
        guard let syncedLyrics else { return false }
        return !LRCParser.parse(syncedLyrics).isEmpty
    }

    public var lyricsResult: LyricsResult {
        if instrumental { return .instrumental }
        if let syncedLyrics {
            let lines = LRCParser.parse(syncedLyrics)
            if !lines.isEmpty { return .synced(lines) }
        }
        if let plain = plainLyrics?.trimmingCharacters(in: .whitespacesAndNewlines), !plain.isEmpty {
            return .plain(plain)
        }
        return .notFound
    }
}
