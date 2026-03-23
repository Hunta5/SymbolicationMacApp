import Foundation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
class CrashLogViewModel: ObservableObject {
    @Published var rawInput: String = ""
    @Published var parsedReport: CrashReport?
    @Published var isSymbolicating = false
    @Published var errorMessage: String?
    @Published var selectedDSYMPaths: [URL] = []
    @Published var selectedSymbolSet: SymbolInfo?
    @Published var inputFileName: String?

    let atosService = AtosService()
    let crashLogParser = CrashLogParser()
    let ksCrashParser = KSCrashParser()
    let symbolManager: SymbolManager

    init(symbolManager: SymbolManager) {
        self.symbolManager = symbolManager
    }

    // MARK: - File Import

    func importFile(url: URL) {
        do {
            let data = try Data(contentsOf: url)
            rawInput = String(data: data, encoding: .utf8) ?? ""
            inputFileName = url.lastPathComponent
            parseInput()
        } catch {
            errorMessage = "Failed to read file: \(error.localizedDescription)"
        }
    }

    func parseInput() {
        errorMessage = nil
        parsedReport = nil

        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // Detect format
        if trimmed.hasPrefix("{") || trimmed.hasPrefix("[") {
            // JSON - KSCrash format
            do {
                var jsonData = trimmed.data(using: .utf8)!
                // If it's an array, take the first element
                if trimmed.hasPrefix("[") {
                    if let array = try JSONSerialization.jsonObject(with: jsonData) as? [[String: Any]],
                       let first = array.first {
                        jsonData = try JSONSerialization.data(withJSONObject: first)
                    }
                }
                parsedReport = try ksCrashParser.parse(jsonData: jsonData)
            } catch {
                errorMessage = "Failed to parse KSCrash report: \(error.localizedDescription)"
            }
        } else {
            // Apple crash log format
            do {
                parsedReport = try crashLogParser.parse(text: trimmed)
            } catch {
                errorMessage = "Failed to parse crash log: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - dSYM Management

    func addDSYM(url: URL) {
        if !selectedDSYMPaths.contains(url) {
            selectedDSYMPaths.append(url)
        }
    }

    func removeDSYM(at index: Int) {
        selectedDSYMPaths.remove(at: index)
    }

    // MARK: - Symbolication

    func symbolicate() async {
        guard var report = parsedReport else {
            errorMessage = "No crash report parsed"
            return
        }

        isSymbolicating = true
        errorMessage = nil

        let arch = detectArch(report: report)

        for threadIdx in report.threads.indices {
            // Group frames by binary name
            var framesByBinary: [String: [(Int, CrashFrame)]] = [:]
            for (frameIdx, frame) in report.threads[threadIdx].frames.enumerated() {
                // Skip already symbolicated frames
                if frame.symbolicated != nil { continue }
                framesByBinary[frame.binaryName, default: []].append((frameIdx, frame))
            }

            for (binaryName, indexedFrames) in framesByBinary {
                let addresses = indexedFrames.map { $0.1.address }
                let loadAddress = indexedFrames.first?.1.loadAddress ?? "0x0"

                // Try to find binary in dSYMs first
                if let dsymPath = findDSYM(for: binaryName) {
                    do {
                        let results = try await atosService.symbolicateWithDSYM(
                            dsymPath: dsymPath,
                            loadAddress: loadAddress,
                            arch: arch,
                            addresses: addresses
                        )
                        for (i, result) in results.enumerated() where i < indexedFrames.count {
                            let frameIdx = indexedFrames[i].0
                            report.threads[threadIdx].frames[frameIdx].symbolicated = result
                        }
                        continue
                    } catch {
                        // Fall through to system symbols
                    }
                }

                // Try system symbols
                if let symbolSet = selectedSymbolSet,
                   let binaryURL = symbolManager.findFrameworkBinary(named: binaryName, in: symbolSet) {
                    do {
                        let results = try await atosService.symbolicate(
                            binaryPath: binaryURL.path,
                            loadAddress: loadAddress,
                            arch: arch,
                            addresses: addresses
                        )
                        for (i, result) in results.enumerated() where i < indexedFrames.count {
                            let frameIdx = indexedFrames[i].0
                            report.threads[threadIdx].frames[frameIdx].symbolicated = result
                        }
                    } catch {
                        // Leave unsymbolicated
                    }
                }
            }
        }

        parsedReport = report
        isSymbolicating = false
    }

    // MARK: - Helpers

    private func detectArch(report: CrashReport) -> String {
        // Try to detect from binary images
        if let arch = report.binaryImages.first?.arch {
            return arch
        }
        // Default to arm64e for modern devices
        return "arm64e"
    }

    private func findDSYM(for binaryName: String) -> String? {
        for dsymURL in selectedDSYMPaths {
            let dsymName = dsymURL.deletingPathExtension().lastPathComponent
            if dsymName == binaryName {
                return dsymURL.path
            }
            // Check inside the dSYM for DWARF binaries
            let dwarfDir = dsymURL.appendingPathComponent("Contents/Resources/DWARF")
            if let contents = try? FileManager.default.contentsOfDirectory(atPath: dwarfDir.path),
               contents.contains(binaryName) {
                return dsymURL.path
            }
        }
        return nil
    }
}
