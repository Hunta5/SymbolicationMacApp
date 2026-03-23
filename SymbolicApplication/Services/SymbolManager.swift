import Foundation

class SymbolManager: ObservableObject {
    @Published var downloadedSymbols: [SymbolInfo] = []

    let baseDirectory: URL

    private var manifestURL: URL {
        baseDirectory.appendingPathComponent("manifest.json")
    }

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        baseDirectory = appSupport.appendingPathComponent("SymbolicApplication/Symbols")
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        try? loadManifest()
    }

    func symbolsDirectory(device: String, version: String) -> URL {
        baseDirectory.appendingPathComponent("\(device)_\(version)")
    }

    func addSymbolSet(device: String, version: String, path: String) {
        let info = SymbolInfo(
            id: UUID(),
            device: device,
            iosVersion: version,
            downloadDate: Date(),
            directoryPath: path
        )
        downloadedSymbols.append(info)
        try? saveManifest()
    }

    func deleteSymbols(_ info: SymbolInfo) throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: info.directoryPath) {
            try fm.removeItem(atPath: info.directoryPath)
        }
        downloadedSymbols.removeAll { $0.id == info.id }
        try saveManifest()
    }

    /// Find a framework binary within extracted DSC symbols
    func findFrameworkBinary(named name: String, in symbolInfo: SymbolInfo) -> URL? {
        let fm = FileManager.default
        let baseURL = symbolInfo.directoryURL

        // Walk directory tree looking for the framework
        guard let enumerator = fm.enumerator(at: baseURL, includingPropertiesForKeys: nil) else {
            return nil
        }

        let frameworkName = name.hasSuffix(".framework") ? name : "\(name).framework"
        let binaryName = name.replacingOccurrences(of: ".framework", with: "")

        for case let fileURL as URL in enumerator {
            if fileURL.lastPathComponent == binaryName &&
               fileURL.deletingLastPathComponent().lastPathComponent == frameworkName {
                return fileURL
            }
            // Also check for standalone dylib
            if fileURL.lastPathComponent == binaryName &&
               fileURL.pathExtension.isEmpty {
                var isDir: ObjCBool = false
                if fm.fileExists(atPath: fileURL.path, isDirectory: &isDir) && !isDir.boolValue {
                    return fileURL
                }
            }
        }

        return nil
    }

    // MARK: - Persistence

    func loadManifest() throws {
        let fm = FileManager.default
        guard fm.fileExists(atPath: manifestURL.path) else {
            downloadedSymbols = []
            return
        }
        let data = try Data(contentsOf: manifestURL)
        downloadedSymbols = try JSONDecoder().decode([SymbolInfo].self, from: data)
    }

    func saveManifest() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        let data = try encoder.encode(downloadedSymbols)
        try data.write(to: manifestURL)
    }
}
