import Foundation
import LyricsCore
import os

/// Menentukan App Group yang benar-benar bisa dipakai setelah app ditandatangani ulang
/// oleh AltStore/Sideloadly (yang bisa menambahkan Team ID ke bundle ID dan App Group).
enum AppGroup {
    struct Resolution: Sendable {
        let identifier: String?
        let containerURL: URL?
        let candidates: [String]
    }

    static let extensionSuffixes = [".LyricsWidget"]
    static let current: Resolution = resolve()

    private static let logger = Logger(subsystem: "dev.carlyrics", category: "app-group")
    private static let probeFileName = ".carlyrics-probe"

    static func resolve(bundle: Bundle = .main, fileManager: FileManager = .default) -> Resolution {
        let info = bundle.infoDictionary ?? [:]
        let candidates = AppGroupCandidates.make(
            configuredGroupID: info["CLAppGroupID"] as? String ?? "",
            baseBundleID: info["CLBaseBundleID"] as? String ?? "",
            actualBundleID: bundle.bundleIdentifier,
            extensionSuffixes: extensionSuffixes,
            declaredGroups: info["ALTAppGroups"] as? [String] ?? []
        )

        for identifier in candidates {
            guard let url = fileManager.containerURL(forSecurityApplicationGroupIdentifier: identifier) else {
                continue
            }
            if isWritable(url) {
                return Resolution(identifier: identifier, containerURL: url, candidates: candidates)
            }
        }

        logger.error("Tidak ada App Group yang bisa dipakai. Kandidat: \(candidates.joined(separator: ", "), privacy: .public)")
        return Resolution(identifier: nil, containerURL: nil, candidates: candidates)
    }

    /// Di iOS, container grup yang tidak ada di entitlements tidak bisa dibaca maupun ditulisi.
    /// File probe hanya ditulis sekali; setelah itu cukup dicek keberadaannya.
    private static func isWritable(_ directory: URL) -> Bool {
        let probe = directory.appendingPathComponent(probeFileName)
        if FileManager.default.fileExists(atPath: probe.path) {
            return true
        }
        do {
            try Data().write(to: probe, options: .atomic)
            return true
        } catch {
            logger.notice("Container \(directory.path, privacy: .public) tidak bisa ditulisi: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }
}
