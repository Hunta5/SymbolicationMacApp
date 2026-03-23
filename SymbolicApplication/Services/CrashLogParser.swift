import Foundation

class CrashLogParser {

    // MARK: - State machine states
    private enum ParseState {
        case header
        case exceptionInfo
        case threadBacktrace(index: Int)
        case binaryImages
        case done
    }

    func parse(text: String) throws -> CrashReport {
        let lines = text.components(separatedBy: "\n")
        var state: ParseState = .header

        var processName = "Unknown"
        var bundleIdentifier: String?
        var osVersion: String?
        var deviceModel: String?
        var exceptionType: String?
        var exceptionCode: String?
        var threads: [CrashThread] = []
        var binaryImages: [BinaryImage] = []
        var currentThreadFrames: [CrashFrame] = []
        var currentThreadIndex = 0
        var currentThreadName: String?
        var currentThreadCrashed = false

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            switch state {
            case .header:
                if trimmed.hasPrefix("Process:") {
                    processName = extractValue(from: trimmed, key: "Process:")
                } else if trimmed.hasPrefix("Identifier:") {
                    bundleIdentifier = extractValue(from: trimmed, key: "Identifier:")
                } else if trimmed.hasPrefix("OS Version:") {
                    osVersion = extractValue(from: trimmed, key: "OS Version:")
                } else if trimmed.hasPrefix("Code Type:") || trimmed.hasPrefix("Hardware Model:") {
                    deviceModel = extractValue(from: trimmed, key: trimmed.hasPrefix("Code Type:") ? "Code Type:" : "Hardware Model:")
                } else if trimmed.hasPrefix("Exception Type:") {
                    exceptionType = extractValue(from: trimmed, key: "Exception Type:")
                    state = .exceptionInfo
                } else if trimmed.starts(with: "Thread ") && trimmed.hasSuffix(":") {
                    let (idx, name, crashed) = parseThreadHeader(trimmed)
                    currentThreadIndex = idx
                    currentThreadName = name
                    currentThreadCrashed = crashed
                    currentThreadFrames = []
                    state = .threadBacktrace(index: idx)
                }

            case .exceptionInfo:
                if trimmed.hasPrefix("Exception Codes:") || trimmed.hasPrefix("Exception Subtype:") {
                    exceptionCode = extractValue(from: trimmed, key: trimmed.components(separatedBy: ":").first! + ":")
                } else if trimmed.starts(with: "Thread ") && trimmed.hasSuffix(":") {
                    let (idx, name, crashed) = parseThreadHeader(trimmed)
                    currentThreadIndex = idx
                    currentThreadName = name
                    currentThreadCrashed = crashed
                    currentThreadFrames = []
                    state = .threadBacktrace(index: idx)
                }

            case .threadBacktrace:
                if trimmed.isEmpty {
                    // End of current thread
                    if !currentThreadFrames.isEmpty {
                        threads.append(CrashThread(
                            threadIndex: currentThreadIndex,
                            name: currentThreadName,
                            crashed: currentThreadCrashed,
                            frames: currentThreadFrames
                        ))
                    }
                    currentThreadFrames = []
                    state = .header
                } else if trimmed.starts(with: "Thread ") && trimmed.hasSuffix(":") {
                    // Save previous thread
                    if !currentThreadFrames.isEmpty {
                        threads.append(CrashThread(
                            threadIndex: currentThreadIndex,
                            name: currentThreadName,
                            crashed: currentThreadCrashed,
                            frames: currentThreadFrames
                        ))
                    }
                    let (idx, name, crashed) = parseThreadHeader(trimmed)
                    currentThreadIndex = idx
                    currentThreadName = name
                    currentThreadCrashed = crashed
                    currentThreadFrames = []
                } else if let frame = parseFrame(trimmed) {
                    currentThreadFrames.append(frame)
                } else if trimmed.hasPrefix("Binary Images:") {
                    if !currentThreadFrames.isEmpty {
                        threads.append(CrashThread(
                            threadIndex: currentThreadIndex,
                            name: currentThreadName,
                            crashed: currentThreadCrashed,
                            frames: currentThreadFrames
                        ))
                    }
                    state = .binaryImages
                }

            case .binaryImages:
                if let image = parseBinaryImage(trimmed) {
                    binaryImages.append(image)
                }

            case .done:
                break
            }
        }

        // Handle last thread if not already saved
        if !currentThreadFrames.isEmpty {
            threads.append(CrashThread(
                threadIndex: currentThreadIndex,
                name: currentThreadName,
                crashed: currentThreadCrashed,
                frames: currentThreadFrames
            ))
        }

        return CrashReport(
            source: .apple,
            processName: processName,
            bundleIdentifier: bundleIdentifier,
            osVersion: osVersion,
            deviceModel: deviceModel,
            exceptionType: exceptionType,
            exceptionCode: exceptionCode,
            threads: threads,
            binaryImages: binaryImages
        )
    }

    // MARK: - Helpers

    private func extractValue(from line: String, key: String) -> String {
        line.replacingOccurrences(of: key, with: "").trimmingCharacters(in: .whitespaces)
    }

    private func parseThreadHeader(_ line: String) -> (index: Int, name: String?, crashed: Bool) {
        // "Thread 0 Crashed:" or "Thread 3 name: Dispatch queue: com.apple.main-thread:"
        let crashed = line.contains("Crashed")
        let pattern = #"Thread (\d+)"#
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(line.startIndex..<line.endIndex, in: line)
        var index = 0
        if let match = regex?.firstMatch(in: line, range: range),
           let idxRange = Range(match.range(at: 1), in: line) {
            index = Int(line[idxRange]) ?? 0
        }

        var name: String?
        let namePattern = #"name:\s*(.+?)(?:\s*Crashed)?:?$"#
        let nameRegex = try? NSRegularExpression(pattern: namePattern)
        if let match = nameRegex?.firstMatch(in: line, range: range),
           let nameRange = Range(match.range(at: 1), in: line) {
            name = String(line[nameRange])
        }

        return (index, name, crashed)
    }

    private func parseFrame(_ line: String) -> CrashFrame? {
        // "4   UIKitCore   0x00000001a2b3c4d5 0x1a2000000 + 11780309"
        // or "4   UIKitCore   0x00000001a2b3c4d5 -[UIViewController viewDidLoad] + 42"
        let pattern = #"^(\d+)\s+(\S+)\s+(0x[0-9a-fA-F]+)\s+(0x[0-9a-fA-F]+)\s+\+\s+(\d+)"#
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(line.startIndex..<line.endIndex, in: line)

        if let match = regex?.firstMatch(in: line, range: range) {
            let idx = Int(extractGroup(line, match: match, group: 1)) ?? 0
            let binary = extractGroup(line, match: match, group: 2)
            let address = extractGroup(line, match: match, group: 3)
            let loadAddr = extractGroup(line, match: match, group: 4)
            let offset = extractGroup(line, match: match, group: 5)

            return CrashFrame(
                frameIndex: idx,
                binaryName: binary,
                address: address,
                loadAddress: loadAddr,
                offset: offset
            )
        }

        // Try symbolicated format: "4   UIKitCore   0x1234 symbolName + 42"
        let symPattern = #"^(\d+)\s+(\S+)\s+(0x[0-9a-fA-F]+)\s+(.+)"#
        let symRegex = try? NSRegularExpression(pattern: symPattern)
        if let match = symRegex?.firstMatch(in: line, range: range) {
            let idx = Int(extractGroup(line, match: match, group: 1)) ?? 0
            let binary = extractGroup(line, match: match, group: 2)
            let address = extractGroup(line, match: match, group: 3)
            let sym = extractGroup(line, match: match, group: 4)

            return CrashFrame(
                frameIndex: idx,
                binaryName: binary,
                address: address,
                loadAddress: "0x0",
                offset: nil,
                symbolicated: sym
            )
        }

        return nil
    }

    private func parseBinaryImage(_ line: String) -> BinaryImage? {
        // "0x1a2000000 - 0x1a3ffffff UIKitCore arm64e <uuid> /path/to/binary"
        let pattern = #"(0x[0-9a-fA-F]+)\s+-\s+(0x[0-9a-fA-F]+)\s+(\S+)\s+(\S+)\s+<([^>]+)>\s+(.*)"#
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(line.startIndex..<line.endIndex, in: line)

        guard let match = regex?.firstMatch(in: line, range: range) else { return nil }

        return BinaryImage(
            name: extractGroup(line, match: match, group: 3),
            loadAddress: extractGroup(line, match: match, group: 1),
            endAddress: extractGroup(line, match: match, group: 2),
            uuid: extractGroup(line, match: match, group: 5),
            path: extractGroup(line, match: match, group: 6),
            arch: extractGroup(line, match: match, group: 4)
        )
    }

    private func extractGroup(_ string: String, match: NSTextCheckingResult, group: Int) -> String {
        guard let range = Range(match.range(at: group), in: string) else { return "" }
        return String(string[range])
    }
}
