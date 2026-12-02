import Foundation

/// Satu baris lirik bersinkron: waktu mulai (detik sejak awal lagu) dan teksnya.
public struct LyricLine: Codable, Equatable, Sendable {
    public let time: TimeInterval
    public let text: String

    public init(time: TimeInterval, text: String) {
        self.time = time
        self.text = text
    }
}

/// Informasi lagu yang sedang diputar, tidak bergantung pada layanan musik tertentu.
public struct TrackInfo: Codable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let artists: [String]
    public let album: String
    public let duration: TimeInterval

    public init(id: String, title: String, artists: [String], album: String, duration: TimeInterval) {
        self.id = id
        self.title = title
        self.artists = artists
        self.album = album
        self.duration = duration
    }

    public var primaryArtist: String { artists.first ?? "" }
}

/// Posisi pemutaran pada satu titik waktu (`capturedAt`).
public struct PlaybackSnapshot: Codable, Equatable, Sendable {
    public let track: TrackInfo
    public let progress: TimeInterval
    public let isPlaying: Bool
    public let capturedAt: Date

    public init(track: TrackInfo, progress: TimeInterval, isPlaying: Bool, capturedAt: Date) {
        self.track = track
        self.progress = progress
        self.isPlaying = isPlaying
        self.capturedAt = capturedAt
    }

    /// Perkiraan posisi lagu pada `date`, dibatasi antara `progress` dan durasi lagu.
    public func position(at date: Date) -> TimeInterval {
        guard isPlaying else { return progress }
        let elapsed = max(0, date.timeIntervalSince(capturedAt))
        return min(track.duration, progress + elapsed)
    }

    /// Perkiraan kapan lagu selesai; `nil` kalau sedang dijeda.
    public var estimatedEndDate: Date? {
        guard isPlaying else { return nil }
        return capturedAt.addingTimeInterval(max(0, track.duration - progress))
    }
}

/// Hasil pencarian lirik untuk satu lagu.
public enum LyricsResult: Codable, Equatable, Sendable {
    case synced([LyricLine])
    case plain(String)
    case instrumental
    case notFound
}
