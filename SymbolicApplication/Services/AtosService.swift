import Foundation

actor AtosService {
    static let atosPath = "/usr/bin/atos"

    /// Symbolicate a batch of addresses for one binary
    func symbolicate(
        binaryPath: String,
        loadAddress: String,
        arch: String,
        addresses: [String]
    ) async throws -> [String] {
        guard !addresses.isEmpty else { return [] }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: Self.atosPath)
        process.arguments = [
            "-o", binaryPath,
            "-l", loadAddress,
            "-arch", arch
        ] + addresses

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        try process.run()
        process.waitUntilExit()

        let outputData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = stderrPipe.fileHandleForReading.readDataToEndOfFile()

        guard process.terminationStatus == 0 else {
            let errorStr = String(data: errorData, encoding: .utf8) ?? "Unknown error"
            throw AtosError.symbolicationFailed(errorStr)
        }

        guard let output = String(data: outputData, encoding: .utf8) else {
            throw AtosError.symbolicationFailed("Could not decode atos output")
        }

        let results = output.components(separatedBy: "\n").filter { !$0.isEmpty }
        return results
    }

    /// Symbolicate using a dSYM bundle
    func symbolicateWithDSYM(
        dsymPath: String,
        loadAddress: String,
        arch: String,
        addresses: [String]
    ) async throws -> [String] {
        // Find the DWARF binary inside the dSYM bundle
        let dsymURL = URL(fileURLWithPath: dsymPath)
        let dwarfDir = dsymURL.appendingPathComponent("Contents/Resources/DWARF")

        let fm = FileManager.default
        guard let contents = try? fm.contentsOfDirectory(atPath: dwarfDir.path),
              let binaryName = contents.first else {
            throw AtosError.dsymNotFound("No DWARF binary found in \(dsymPath)")
        }

        let binaryPath = dwarfDir.appendingPathComponent(binaryName).path
        return try await symbolicate(
            binaryPath: binaryPath,
            loadAddress: loadAddress,
            arch: arch,
            addresses: addresses
        )
    }
}

enum AtosError: LocalizedError {
    case symbolicationFailed(String)
    case dsymNotFound(String)

    var errorDescription: String? {
        switch self {
        case .symbolicationFailed(let msg): return "Symbolication failed: \(msg)"
        case .dsymNotFound(let msg): return "dSYM not found: \(msg)"
        }
    }
}
