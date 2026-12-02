import Foundation

/// Respons `GET https://api.spotify.com/v1/me/player/currently-playing`.
/// Semua field opsional karena iklan, podcast, dan file lokal punya bentuk berbeda.
public struct SpotifyCurrentlyPlaying: Decodable, Equatable, Sendable {
    public let progressMs: Int?
    public let isPlaying: Bool
    public let currentlyPlayingType: String?
    public let item: SpotifyItem?

    public init(progressMs: Int?, isPlaying: Bool, currentlyPlayingType: String?, item: SpotifyItem?) {
        self.progressMs = progressMs
        self.isPlaying = isPlaying
        self.currentlyPlayingType = currentlyPlayingType
        self.item = item
    }

    private enum CodingKeys: String, CodingKey {
        case progressMs = "progress_ms"
        case isPlaying = "is_playing"
        case currentlyPlayingType = "currently_playing_type"
        case item
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        progressMs = try container.decodeIfPresent(Int.self, forKey: .progressMs)
        isPlaying = try container.decodeIfPresent(Bool.self, forKey: .isPlaying) ?? false
        currentlyPlayingType = try container.decodeIfPresent(String.self, forKey: .currentlyPlayingType)
        item = try container.decodeIfPresent(SpotifyItem.self, forKey: .item)
    }

    public static func decode(from data: Data) throws -> SpotifyCurrentlyPlaying {
        try JSONDecoder().decode(SpotifyCurrentlyPlaying.self, from: data)
    }
}

/// Lagu (atau episode) di dalam respons Spotify, dipipihkan ke field yang kita perlukan.
public struct SpotifyItem: Decodable, Equatable, Sendable {
    public let id: String?
    public let name: String?
    public let durationMs: Int?
    public let albumName: String?
    public let artistNames: [String]
    public let isLocal: Bool

    public init(id: String?, name: String?, durationMs: Int?, albumName: String?, artistNames: [String], isLocal: Bool) {
        self.id = id
        self.name = name
        self.durationMs = durationMs
        self.albumName = albumName
        self.artistNames = artistNames
        self.isLocal = isLocal
    }

    private struct NamedObject: Decodable {
        let name: String?
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, album, artists
        case durationMs = "duration_ms"
        case isLocal = "is_local"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        durationMs = try container.decodeIfPresent(Int.self, forKey: .durationMs)
        albumName = try container.decodeIfPresent(NamedObject.self, forKey: .album)?.name
        artistNames = (try container.decodeIfPresent([NamedObject].self, forKey: .artists) ?? []).compactMap(\.name)
        isLocal = try container.decodeIfPresent(Bool.self, forKey: .isLocal) ?? false
    }
}

extension PlaybackSnapshot {
    /// Mengubah respons Spotify menjadi snapshot. `nil` untuk iklan, podcast, atau data tidak lengkap.
    /// Posisi dikoreksi setengah waktu round-trip karena `progress_ms` diukur saat server menjawab.
    public init?(spotify response: SpotifyCurrentlyPlaying, receivedAt: Date, roundTrip: TimeInterval) {
        guard (response.currentlyPlayingType ?? "track") == "track",
              let item = response.item,
              let name = item.name, !name.isEmpty,
              let durationMs = item.durationMs, durationMs > 0 else { return nil }

        let duration = TimeInterval(durationMs) / 1000
        let reported = TimeInterval(response.progressMs ?? 0) / 1000
        let latency = response.isPlaying ? max(0, roundTrip) / 2 : 0
        let id = item.id ?? "local:" + ([name] + item.artistNames).joined(separator: "|")

        self.init(
            track: TrackInfo(
                id: id,
                title: name,
                artists: item.artistNames,
                album: item.albumName ?? "",
                duration: duration
            ),
            progress: min(duration, reported + latency),
            isPlaying: response.isPlaying,
            capturedAt: receivedAt
        )
    }
}
