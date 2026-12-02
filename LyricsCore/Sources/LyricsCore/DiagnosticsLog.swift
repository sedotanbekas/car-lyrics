import Foundation

/// Satu catatan log diagnostik yang dibagi antara app dan widget lewat App Group.
public struct DiagnosticEntry: Codable, Equatable, Sendable {
    public enum Source: String, Codable, Sendable {
        case app
        case widget
    }

    public let date: Date
    public let source: Source
    public let message: String

    public init(date: Date, source: Source, message: String) {
        self.date = date
        self.source = source
        self.message = message
    }
}

/// Operasi murni untuk log diagnostik (ring buffer, ringkasan, teks untuk dibagikan).
public enum DiagnosticsLog {
    public static let defaultLimit = 300
    /// Awalan pesan yang ditulis widget setiap kali timeline-nya dimuat ulang.
    public static let widgetReloadPrefix = "reload"

    /// Mengembalikan array baru berisi `entries` + `entry`, hanya menyimpan `limit` entri terbaru.
    public static func appending(
        _ entry: DiagnosticEntry,
        to entries: [DiagnosticEntry],
        limit: Int = defaultLimit
    ) -> [DiagnosticEntry] {
        guard limit > 0 else { return [] }
        return Array((entries + [entry]).suffix(limit))
    }

    public static func count(
        in entries: [DiagnosticEntry],
        source: DiagnosticEntry.Source,
        messagePrefix: String,
        since: Date
    ) -> Int {
        entries.filter { $0.source == source && $0.date >= since && $0.message.hasPrefix(messagePrefix) }.count
    }

    public static func render(_ entries: [DiagnosticEntry], formatter: (Date) -> String) -> String {
        entries
            .map { "\(formatter($0.date)) [\($0.source.rawValue)] \($0.message)" }
            .joined(separator: "\n")
    }
}
