import Foundation

struct SymbolInfo: Identifiable, Codable, Hashable {
    let id: UUID
    let device: String
    let iosVersion: String
    let downloadDate: Date
    let directoryPath: String

    var displayName: String {
        "\(device) - iOS \(iosVersion)"
    }

    var directoryURL: URL {
        URL(fileURLWithPath: directoryPath)
    }
}
