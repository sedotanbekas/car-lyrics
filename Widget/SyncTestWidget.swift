import AppIntents
import LyricsCore
import SwiftUI
import WidgetKit

/// ID widget. Sengaja di luar tipe `Widget` (yang terisolasi ke main actor)
/// supaya bisa dipakai dari AppIntent tanpa melompat ke main actor.
enum WidgetKind {
    static let syncTest = "SyncTestWidget"
}

/// Widget uji Fase 1: berganti "Baris N" tiap 3 detik lewat timeline entries,
/// supaya ketepatan waktu bisa dibandingkan dengan jam berdetik di bawahnya.
enum SpikeConfig {
    static let interval: TimeInterval = 3
    /// 60 entri × 3 detik = 3 menit per timeline, lalu widget minta reload (.atEnd).
    static let entryCount = 60
}

struct SyncTestEntry: TimelineEntry {
    let date: Date
    let lineNumber: Int
    let sharedText: String
}

struct SyncTestProvider: TimelineProvider {
    func placeholder(in context: Context) -> SyncTestEntry {
        SyncTestEntry(date: Date(), lineNumber: 1, sharedText: "App Group: -")
    }

    func getSnapshot(in context: Context, completion: @escaping (SyncTestEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SyncTestEntry>) -> Void) {
        let now = Date()
        let store = SharedStore.current
        store?.appendLog(
            "\(DiagnosticsLog.widgetReloadPrefix) timeline (\(String(describing: context.family)))",
            source: .widget,
            date: now
        )
        let sharedText = Self.describe(note: store?.readNote(), hasStore: store != nil)

        let entries = (0..<SpikeConfig.entryCount).map { index in
            SyncTestEntry(
                date: now.addingTimeInterval(Double(index) * SpikeConfig.interval),
                lineNumber: index + 1,
                sharedText: sharedText
            )
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private static func describe(note: SpikeNote?, hasStore: Bool) -> String {
        guard hasStore else { return "App Group: TIDAK terbaca" }
        guard let note else { return "App Group OK, belum ada nilai" }
        return "Nilai dari app: #\(note.counter)"
    }
}

struct SyncTestView: View {
    let entry: SyncTestEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Baris \(entry.lineNumber)")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text("jadwal \(entry.date, format: .dateTime.hour().minute().second())")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 4) {
                Text("jam")
                Text(timerInterval: Self.clockRange(around: entry.date), countsDown: false)
                    .monospacedDigit()
            }
            .font(.caption)
            Text(entry.sharedText)
                .font(.caption2)
                .lineLimit(2)
            Spacer(minLength: 0)
            Button(intent: ReloadSpikeIntent()) {
                Label("Muat ulang", systemImage: "arrow.clockwise")
                    .font(.caption2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    /// Hitungan naik sejak tengah malam = jam saat ini (j:mm:dd), diperbarui sistem tiap detik.
    private static func clockRange(around date: Date) -> ClosedRange<Date> {
        let start = Calendar.current.startOfDay(for: date)
        return start...start.addingTimeInterval(86_400)
    }
}

struct SyncTestWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.syncTest, provider: SyncTestProvider()) { entry in
            SyncTestView(entry: entry)
        }
        .configurationDisplayName("Tes Sinkron CarLyrics")
        .description("Uji coba: ganti baris tiap 3 detik untuk mengukur ketepatan waktu di CarPlay.")
        .supportedFamilies([.systemSmall])
    }
}
