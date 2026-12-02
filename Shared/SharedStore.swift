import Foundation
import LyricsCore
import os

/// Penyimpanan bersama app <-> widget di container App Group.
/// Semua akses file dikoordinasikan (`NSFileCoordinator`) karena app dan widget
/// berjalan di proses berbeda.
struct SharedStore {
    let containerURL: URL

    static var current: SharedStore? {
        AppGroup.current.containerURL.map { SharedStore(containerURL: $0) }
    }

    private static let logger = Logger(subsystem: "dev.carlyrics", category: "shared-store")
    private static let logFileName = "diagnostics.json"
    private static let noteFileName = "spike-note.json"

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    // MARK: - Log diagnostik

    func readLog() -> [DiagnosticEntry] {
        read([DiagnosticEntry].self, from: Self.logFileName) ?? []
    }

    func appendLog(_ message: String, source: DiagnosticEntry.Source, date: Date = Date()) {
        let entry = DiagnosticEntry(date: date, source: source, message: message)
        coordinateWrite(at: fileURL(Self.logFileName)) { target in
            let existing = decode([DiagnosticEntry].self, at: target) ?? []
            _ = write(DiagnosticsLog.appending(entry, to: existing), to: target)
        }
    }

    func clearLog() {
        coordinateWrite(at: fileURL(Self.logFileName)) { target in
            _ = write([DiagnosticEntry](), to: target)
        }
    }

    // MARK: - Nilai uji spike

    func readNote() -> SpikeNote? {
        read(SpikeNote.self, from: Self.noteFileName)
    }

    func writeNote(_ note: SpikeNote) -> Bool {
        var succeeded = false
        coordinateWrite(at: fileURL(Self.noteFileName)) { target in
            succeeded = write(note, to: target)
        }
        return succeeded
    }

    // MARK: - Bantuan file

    private func fileURL(_ name: String) -> URL {
        containerURL.appendingPathComponent(name)
    }

    private func read<T: Decodable>(_ type: T.Type, from name: String) -> T? {
        var result: T?
        coordinateRead(at: fileURL(name)) { target in
            result = decode(type, at: target)
        }
        return result
    }

    private func decode<T: Decodable>(_ type: T.Type, at url: URL) -> T? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            let data = try Data(contentsOf: url)
            return try Self.decoder.decode(type, from: data)
        } catch {
            Self.logger.error("Gagal membaca \(url.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func write<T: Encodable>(_ value: T, to url: URL) -> Bool {
        do {
            let data = try Self.encoder.encode(value)
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return true
        } catch {
            Self.logger.error("Gagal menulis \(url.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    private func coordinateRead(at url: URL, _ accessor: (URL) -> Void) {
        var coordinationError: NSError?
        NSFileCoordinator(filePresenter: nil).coordinate(readingItemAt: url, options: [], error: &coordinationError, byAccessor: accessor)
        if let coordinationError {
            Self.logger.error("Koordinasi baca gagal: \(coordinationError.localizedDescription, privacy: .public)")
        }
    }

    private func coordinateWrite(at url: URL, _ accessor: (URL) -> Void) {
        var coordinationError: NSError?
        NSFileCoordinator(filePresenter: nil).coordinate(writingItemAt: url, options: [], error: &coordinationError, byAccessor: accessor)
        if let coordinationError {
            Self.logger.error("Koordinasi tulis gagal: \(coordinationError.localizedDescription, privacy: .public)")
        }
    }
}
