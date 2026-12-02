import Foundation

/// Menyusun daftar App Group ID yang mungkin dipakai setelah app ditandatangani ulang.
///
/// AltStore/Sideloadly dengan Apple ID gratis bisa menambahkan Team ID ke bundle ID
/// (mis. `dev.carlyrics.app` → `dev.carlyrics.app.ABCDE12345`) dan ikut mengganti App Group.
/// Urutan: grup yang dideklarasikan penanda tangan, grup bawaan, grup bawaan + akhiran,
/// lalu `group.<bundle app sebenarnya>`. Duplikat dibuang, urutan dipertahankan.
public enum AppGroupCandidates {
    public static func make(
        configuredGroupID: String,
        baseBundleID: String,
        actualBundleID: String?,
        extensionSuffixes: [String],
        declaredGroups: [String]
    ) -> [String] {
        var candidates = declaredGroups
        candidates.append(configuredGroupID)

        if let actualBundleID, !actualBundleID.isEmpty {
            let appBundleID = stripExtensionSuffix(actualBundleID, suffixes: extensionSuffixes)
            let basePrefix = baseBundleID + "."
            if !configuredGroupID.isEmpty, !baseBundleID.isEmpty, appBundleID.hasPrefix(basePrefix) {
                let addition = String(appBundleID.dropFirst(basePrefix.count))
                if !addition.isEmpty {
                    candidates.append(configuredGroupID + "." + addition)
                }
            }
            candidates.append("group." + appBundleID)
        }

        let cleaned = candidates
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        return unique(cleaned)
    }

    /// Bundle ID extension → bundle ID app induknya.
    static func stripExtensionSuffix(_ bundleID: String, suffixes: [String]) -> String {
        for suffix in suffixes where !suffix.isEmpty && bundleID.count > suffix.count && bundleID.hasSuffix(suffix) {
            return String(bundleID.dropLast(suffix.count))
        }
        return bundleID
    }

    private static func unique(_ values: [String]) -> [String] {
        var seen = Set<String>()
        return values.filter { seen.insert($0).inserted }
    }
}
