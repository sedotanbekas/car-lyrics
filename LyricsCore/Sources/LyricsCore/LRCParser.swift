import Foundation

/// Parser format LRC: `[mm:ss.xx] teks`.
///
/// Mendukung beberapa timestamp di satu baris, tag `[offset:±ms]`
/// (positif = lirik muncul lebih awal), dan menghapus timestamp per kata `<mm:ss.xx>`.
/// Baris metadata (`[ar:...]`, `[ti:...]`) dan baris tanpa timestamp diabaikan.
public enum LRCParser {
    public static func parse(_ source: String) -> [LyricLine] {
        var stamped: [(time: TimeInterval, order: Int, text: String)] = []
        var offset: TimeInterval = 0

        for rawLine in source.components(separatedBy: .newlines) {
            let parsed = parseLine(rawLine)
            if let lineOffset = parsed.offset {
                offset = lineOffset
            }
            for time in parsed.times {
                stamped.append((time: time, order: stamped.count, text: parsed.text))
            }
        }

        return stamped
            .map { (time: max(0, $0.time - offset), order: $0.order, text: $0.text) }
            .sorted { ($0.time, $0.order) < ($1.time, $1.order) }
            .map { LyricLine(time: $0.time, text: $0.text) }
    }

    // MARK: - Baris

    private struct ParsedLine {
        let times: [TimeInterval]
        let text: String
        let offset: TimeInterval?
    }

    private static func parseLine(_ rawLine: String) -> ParsedLine {
        var rest = Substring(rawLine.trimmingCharacters(in: .whitespaces))
        var times: [TimeInterval] = []

        while rest.first == "[", let close = rest.firstIndex(of: "]") {
            let tag = rest[rest.index(after: rest.startIndex)..<close]
            if let time = parseTimestamp(tag) {
                times.append(time)
                rest = rest[rest.index(after: close)...]
            } else if times.isEmpty {
                // Baris metadata seperti [ar:...] atau [offset:...].
                return ParsedLine(times: [], text: "", offset: parseOffset(tag))
            } else {
                // Kurung setelah timestamp adalah bagian dari teks, mis. "[Reff]".
                break
            }
        }

        return ParsedLine(times: times, text: cleanText(rest), offset: nil)
    }

    // MARK: - Timestamp

    /// `mm:ss`, `mm:ss.xx(x)`, atau `mm:ss:xx`.
    static func parseTimestamp(_ tag: Substring) -> TimeInterval? {
        let parts = tag.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2 || parts.count == 3,
              let minutes = parseDigits(parts[0]),
              let seconds = parseSeconds(parts[1]),
              seconds < 60 else { return nil }

        var fraction: TimeInterval = 0
        if parts.count == 3 {
            guard !parts[1].contains("."),
                  parseDigits(parts[2]) != nil,
                  let value = Double("0." + parts[2]) else { return nil }
            fraction = value
        }
        return TimeInterval(minutes) * 60 + seconds + fraction
    }

    private static func parseDigits(_ text: Substring) -> Int? {
        guard !text.isEmpty, text.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return Int(text)
    }

    private static func parseSeconds(_ text: Substring) -> Double? {
        guard let first = text.first, first != ".",
              text.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == ".") }) else { return nil }
        return Double(text)
    }

    private static func parseOffset(_ tag: Substring) -> TimeInterval? {
        let lowered = tag.lowercased()
        let prefix = "offset:"
        guard lowered.hasPrefix(prefix) else { return nil }
        let value = lowered.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces)
        guard let milliseconds = Int(value) else { return nil }
        return TimeInterval(milliseconds) / 1000
    }

    // MARK: - Teks

    private static func cleanText(_ text: Substring) -> String {
        var result = ""
        var index = text.startIndex
        while index < text.endIndex {
            if text[index] == "<",
               let close = text[index...].firstIndex(of: ">"),
               parseTimestamp(text[text.index(after: index)..<close]) != nil {
                index = text.index(after: close)
            } else {
                result.append(text[index])
                index = text.index(after: index)
            }
        }
        return result.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
}
