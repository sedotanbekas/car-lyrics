import Foundation

/// Nilai yang ditulis app ke App Group dan dibaca widget (uji Fase 1a).
struct SpikeNote: Codable, Equatable {
    let counter: Int
    let writtenAt: Date
}
