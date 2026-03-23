import Foundation

actor IPSWService {
    static let ipswPath = "/opt/homebrew/bin/ipsw"

    func fetchDeviceList() async throws -> [DeviceInfo] {
        // Use built-in device list since ipsw device-list output varies
        return DeviceInfo.commonDevices
    }

    func downloadSymbols(
        device: String,
        version: String,
        outputDir: String,
        progressHandler: @escaping @Sendable (String) -> Void
    ) async throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: Self.ipswPath)
        process.arguments = [
            "download", "ipsw",
            "--device", device,
            "--version", version,
            "--dyld",
            "--kernel",
            "--output", outputDir
        ]

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        // Stream stdout
        stdoutPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if !data.isEmpty, let str = String(data: data, encoding: .utf8) {
                progressHandler(str)
            }
        }

        // Stream stderr
        stderrPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if !data.isEmpty, let str = String(data: data, encoding: .utf8) {
                progressHandler(str)
            }
        }

        try process.run()

        return try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { proc in
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                stderrPipe.fileHandleForReading.readabilityHandler = nil

                if proc.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: IPSWError.downloadFailed(
                        "ipsw exited with code \(proc.terminationStatus)"
                    ))
                }
            }
        }
    }

    func cancelDownload(_ process: Process) {
        if process.isRunning {
            process.terminate()
        }
    }
}

enum IPSWError: LocalizedError {
    case downloadFailed(String)
    case deviceListFailed(String)

    var errorDescription: String? {
        switch self {
        case .downloadFailed(let msg): return "Download failed: \(msg)"
        case .deviceListFailed(let msg): return "Device list failed: \(msg)"
        }
    }
}
