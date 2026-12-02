import Foundation

/// Apa yang ditampilkan widget pada satu waktu.
public struct LyricsFrame: Equatable, Sendable {
    public let date: Date
    /// Indeks baris aktif; `nil` sebelum baris pertama.
    public let index: Int?
    public let current: String?
    public let next: String?

    public init(date: Date, index: Int?, current: String?, next: String?) {
        self.date = date
        self.index = index
        self.current = current
        self.next = next
    }
}

/// Lirik bersinkron yang sudah diurutkan, plus perhitungan jadwal tampilannya.
public struct LyricsTimeline: Equatable, Sendable {
    public let lines: [LyricLine]

    public init(lines: [LyricLine]) {
        self.lines = lines.enumerated()
            .sorted { ($0.element.time, $0.offset) < ($1.element.time, $1.offset) }
            .map(\.element)
    }

    /// Indeks baris terakhir yang waktunya `<= position`; `nil` sebelum baris pertama.
    public func lineIndex(at position: TimeInterval) -> Int? {
        var low = 0
        var high = lines.count
        while low < high {
            let mid = (low + high) / 2
            if lines[mid].time <= position {
                low = mid + 1
            } else {
                high = mid
            }
        }
        return low == 0 ? nil : low - 1
    }

    public func frame(at position: TimeInterval, date: Date) -> LyricsFrame {
        makeFrame(index: lineIndex(at: position), date: date)
    }

    /// Frame mulai dari `now` (posisi lagu `position`), lalu satu frame per baris berikutnya.
    /// Baris yang dimulai pada/setelah `trackDuration` tidak dijadwalkan.
    public func frames(
        from position: TimeInterval,
        now: Date,
        trackDuration: TimeInterval? = nil,
        maxCount: Int
    ) -> [LyricsFrame] {
        guard maxCount > 0 else { return [] }

        let currentIndex = lineIndex(at: position)
        var result = [makeFrame(index: currentIndex, date: now)]
        let firstUpcoming = (currentIndex ?? -1) + 1

        for index in firstUpcoming..<lines.count {
            guard result.count < maxCount else { break }
            let line = lines[index]
            if let trackDuration, line.time >= trackDuration { break }
            result.append(makeFrame(index: index, date: now.addingTimeInterval(line.time - position)))
        }
        return result
    }

    private func makeFrame(index: Int?, date: Date) -> LyricsFrame {
        guard let index else {
            return LyricsFrame(date: date, index: nil, current: nil, next: lines.first?.text)
        }
        let nextIndex = index + 1
        return LyricsFrame(
            date: date,
            index: index,
            current: lines[index].text,
            next: nextIndex < lines.count ? lines[nextIndex].text : nil
        )
    }
}
