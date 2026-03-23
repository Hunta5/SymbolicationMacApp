import Foundation

enum CrashReportSource: String {
    case apple
    case kscrash
}

struct CrashFrame: Identifiable {
    let id = UUID()
    let frameIndex: Int
    let binaryName: String
    let address: String
    let loadAddress: String
    let offset: String?
    var symbolicated: String?

    var displayText: String {
        if let sym = symbolicated {
            return "\(frameIndex)\t\(binaryName)\t\(sym)"
        }
        return "\(frameIndex)\t\(binaryName)\t\(address) (\(loadAddress) + \(offset ?? "?"))"
    }
}

struct CrashThread: Identifiable {
    let id = UUID()
    let threadIndex: Int
    let name: String?
    let crashed: Bool
    var frames: [CrashFrame]
}

struct BinaryImage: Identifiable {
    let id = UUID()
    let name: String
    let loadAddress: String
    let endAddress: String?
    let uuid: String?
    let path: String?
    let arch: String?
}

struct CrashReport: Identifiable {
    let id = UUID()
    let source: CrashReportSource
    var processName: String
    var bundleIdentifier: String?
    var osVersion: String?
    var deviceModel: String?
    var exceptionType: String?
    var exceptionCode: String?
    var threads: [CrashThread]
    var binaryImages: [BinaryImage]

    var crashedThread: CrashThread? {
        threads.first(where: { $0.crashed })
    }

    var formattedOutput: String {
        var lines: [String] = []
        lines.append("Process:    \(processName)")
        if let bundle = bundleIdentifier { lines.append("Bundle ID:  \(bundle)") }
        if let os = osVersion { lines.append("OS Version: \(os)") }
        if let device = deviceModel { lines.append("Device:     \(device)") }
        if let exc = exceptionType { lines.append("Exception:  \(exc)") }
        if let code = exceptionCode { lines.append("Code:       \(code)") }
        lines.append("")

        for thread in threads {
            let crashedMark = thread.crashed ? " (Crashed)" : ""
            let nameMark = thread.name.map { " - \($0)" } ?? ""
            lines.append("Thread \(thread.threadIndex)\(nameMark)\(crashedMark):")
            for frame in thread.frames {
                lines.append("  \(frame.displayText)")
            }
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }
}
