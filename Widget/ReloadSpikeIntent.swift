import AppIntents
import LyricsCore
import WidgetKit

/// Tombol "Muat ulang" di widget tes. Sekaligus menguji apakah tombol widget
/// bisa ditekan dari layar sentuh CarPlay (cadangan untuk lagu yang di-skip).
struct ReloadSpikeIntent: AppIntent {
    static let title: LocalizedStringResource = "Muat ulang widget tes"

    func perform() async throws -> some IntentResult {
        SharedStore.current?.appendLog("tombol muat ulang ditekan", source: .widget)
        WidgetCenter.shared.reloadTimelines(ofKind: SyncTestWidget.kind)
        return .result()
    }
}
