// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LyricsCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [
        // Statis supaya di-link langsung ke app dan widget, bukan framework terpisah di IPA.
        .library(name: "LyricsCore", type: .static, targets: ["LyricsCore"])
    ],
    targets: [
        .target(name: "LyricsCore"),
        .testTarget(name: "LyricsCoreTests", dependencies: ["LyricsCore"])
    ]
)
