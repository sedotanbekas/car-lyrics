import LyricsCore
import SwiftUI
import WidgetKit

/// Layar uji Fase 1: status App Group, tulis nilai untuk widget, jumlah reload, dan log.
struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var resolution = AppGroup.current
    @State private var note: SpikeNote?
    @State private var log: [DiagnosticEntry] = []
    @State private var writeFailed = false

    private var store: SharedStore? {
        resolution.containerURL.map { SharedStore(containerURL: $0) }
    }

    var body: some View {
        NavigationStack {
            List {
                appGroupSection
                widgetTestSection
                reloadSummarySection
                logSection
            }
            .navigationTitle("CarLyrics · Tes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: renderedLog) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
            .refreshable { refresh() }
        }
        .onAppear(perform: refresh)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refresh() }
        }
    }

    // MARK: - Bagian layar

    private var appGroupSection: some View {
        Section("App Group") {
            if let identifier = resolution.identifier {
                Label("Terhubung", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text(identifier)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
            } else {
                Label("Tidak ada App Group yang bisa dipakai", systemImage: "xmark.octagon.fill")
                    .foregroundStyle(.red)
            }
            DisclosureGroup("Kandidat yang dicoba (\(resolution.candidates.count))") {
                ForEach(resolution.candidates, id: \.self) { candidate in
                    Text(candidate).font(.footnote.monospaced())
                }
            }
        }
    }

    private var widgetTestSection: some View {
        Section {
            Button("Tulis nilai & muat ulang widget", action: writeNoteAndReload)
                .disabled(store == nil)
            if let note {
                LabeledContent("Nilai terakhir", value: "#\(note.counter)")
                LabeledContent("Ditulis", value: note.writtenAt.formatted(date: .omitted, time: .standard))
            }
            if writeFailed {
                Text("Gagal menulis ke App Group. Lihat log.")
                    .foregroundStyle(.red)
            }
        } header: {
            Text("Tes widget")
        } footer: {
            Text("Widget \"Tes Sinkron CarLyrics\" harus menampilkan nilai yang sama setelah dimuat ulang.")
        }
    }

    private var reloadSummarySection: some View {
        Section("Reload timeline widget") {
            LabeledContent("1 jam terakhir", value: "\(reloadCount(hours: 1))")
            LabeledContent("24 jam terakhir", value: "\(reloadCount(hours: 24))")
        }
    }

    private var logSection: some View {
        Section("Log (terbaru di atas)") {
            if log.isEmpty {
                Text("Belum ada log.").foregroundStyle(.secondary)
            }
            ForEach(Array(log.reversed().enumerated()), id: \.offset) { _, entry in
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.message).font(.footnote)
                    Text("\(entry.source.rawValue) · \(entry.date.formatted(date: .abbreviated, time: .standard))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            if !log.isEmpty {
                Button("Hapus log", role: .destructive, action: clearLog)
            }
        }
    }

    // MARK: - Aksi

    private func refresh() {
        note = store?.readNote()
        log = store?.readLog() ?? []
    }

    private func writeNoteAndReload() {
        guard let store else { return }
        let next = SpikeNote(counter: (note?.counter ?? 0) + 1, writtenAt: Date())
        writeFailed = !store.writeNote(next)
        store.appendLog("app menulis nilai #\(next.counter)", source: .app)
        WidgetCenter.shared.reloadAllTimelines()
        refresh()
    }

    private func clearLog() {
        store?.clearLog()
        refresh()
    }

    private func reloadCount(hours: Double) -> Int {
        DiagnosticsLog.count(
            in: log,
            source: .widget,
            messagePrefix: DiagnosticsLog.widgetReloadPrefix,
            since: Date().addingTimeInterval(-hours * 3600)
        )
    }

    private var renderedLog: String {
        let header = "CarLyrics spike · App Group: \(resolution.identifier ?? "tidak ada")"
        let body = DiagnosticsLog.render(log) { $0.formatted(.iso8601) }
        return header + "\n" + body
    }
}
