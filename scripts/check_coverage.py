"""Gagal (exit 1) kalau line coverage kode sumber LyricsCore di bawah ambang.

Pemakaian: python3 scripts/check_coverage.py <codecov.json> <ambang-persen>
`codecov.json` adalah hasil `swift test --enable-code-coverage`
(lokasinya dari `swift test --show-codecov-path`).
"""
import json
import sys

SOURCE_MARKER = "/Sources/LyricsCore/"


def main() -> int:
    if len(sys.argv) != 3:
        print("pemakaian: check_coverage.py <codecov.json> <ambang-persen>", file=sys.stderr)
        return 2

    path, threshold = sys.argv[1], float(sys.argv[2])
    try:
        with open(path, encoding="utf-8") as handle:
            report = json.load(handle)
    except (OSError, json.JSONDecodeError) as error:
        print(f"tidak bisa membaca laporan coverage {path}: {error}", file=sys.stderr)
        return 2

    covered = total = 0
    for data in report.get("data", []):
        for entry in data.get("files", []):
            filename = entry.get("filename", "")
            if SOURCE_MARKER not in filename:
                continue
            lines = entry["summary"]["lines"]
            covered += lines["covered"]
            total += lines["count"]
            print(f"  {lines['percent']:6.1f}%  {filename.split(SOURCE_MARKER)[-1]}")

    if total == 0:
        print("tidak ada file LyricsCore di laporan coverage", file=sys.stderr)
        return 1

    percent = 100.0 * covered / total
    print(f"LyricsCore line coverage: {percent:.1f}% ({covered}/{total}), ambang {threshold:.0f}%")
    return 0 if percent >= threshold else 1


if __name__ == "__main__":
    sys.exit(main())
