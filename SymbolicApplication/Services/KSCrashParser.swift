import Foundation

class KSCrashParser {

    func parse(jsonData: Data) throws -> CrashReport {
        let decoder = JSONDecoder()
        let ksReport = try decoder.decode(KSCrashJSON.self, from: jsonData)
        return convertToCrashReport(ksReport)
    }

    func parse(jsonString: String) throws -> CrashReport {
        guard let data = jsonString.data(using: .utf8) else {
            throw KSCrashParseError.invalidJSON("Could not convert string to data")
        }
        return try parse(jsonData: data)
    }

    private func convertToCrashReport(_ ks: KSCrashJSON) -> CrashReport {
        let processName = ks.system?.process_name
            ?? ks.report?.process_name
            ?? "Unknown"

        let bundleID = ks.system?.CFBundleIdentifier
        let osVersion: String? = {
            guard let name = ks.system?.system_name,
                  let ver = ks.system?.system_version else { return nil }
            return "\(name) \(ver)"
        }()
        let deviceModel = ks.system?.machine

        // Exception info
        var exceptionType: String?
        var exceptionCode: String?
        if let error = ks.crash?.error {
            if let mach = error.mach {
                exceptionType = mach.exception_name
                exceptionCode = mach.code_name
            }
            if let signal = error.signal {
                let sigName = signal.name ?? "Unknown"
                if exceptionType != nil {
                    exceptionType = "\(exceptionType!) (\(sigName))"
                } else {
                    exceptionType = sigName
                }
            }
            if let nse = error.nsexception {
                exceptionType = nse.name ?? exceptionType
            }
            if let reason = error.reason {
                exceptionCode = reason
            }
        }

        // Binary images lookup
        var imagesByAddr: [UInt64: KSCrashBinaryImage] = [:]
        for img in ks.binary_images ?? [] {
            if let addr = img.image_addr {
                imagesByAddr[addr] = img
            }
        }

        // Threads
        var threads: [CrashThread] = []
        for ksThread in ks.crash?.threads ?? [] {
            let threadIndex = ksThread.index ?? threads.count
            let crashed = ksThread.crashed ?? ksThread.current_thread ?? false
            let name = ksThread.name

            var frames: [CrashFrame] = []
            for (i, ksFrame) in (ksThread.backtrace?.contents ?? []).enumerated() {
                let address = ksFrame.instruction_addr.map { String(format: "0x%llx", $0) } ?? "0x0"
                let loadAddress = ksFrame.object_addr.map { String(format: "0x%llx", $0) } ?? "0x0"
                let binaryName = ksFrame.object_name ?? "???"

                let offset: String? = {
                    guard let instrAddr = ksFrame.instruction_addr,
                          let objAddr = ksFrame.object_addr else { return nil }
                    return String(instrAddr - objAddr)
                }()

                // If KSCrash already has a symbol, use it
                let existingSymbol = ksFrame.symbol_name

                frames.append(CrashFrame(
                    frameIndex: i,
                    binaryName: binaryName,
                    address: address,
                    loadAddress: loadAddress,
                    offset: offset,
                    symbolicated: existingSymbol
                ))
            }

            threads.append(CrashThread(
                threadIndex: threadIndex,
                name: name,
                crashed: crashed,
                frames: frames
            ))
        }

        // Binary images
        let binaryImages = (ks.binary_images ?? []).compactMap { img -> BinaryImage? in
            guard let addr = img.image_addr else { return nil }
            let endAddr = img.image_size.map { addr + $0 }
            return BinaryImage(
                name: img.name?.components(separatedBy: "/").last ?? "Unknown",
                loadAddress: String(format: "0x%llx", addr),
                endAddress: endAddr.map { String(format: "0x%llx", $0) },
                uuid: img.uuid,
                path: img.name,
                arch: nil
            )
        }

        return CrashReport(
            source: .kscrash,
            processName: processName,
            bundleIdentifier: bundleID,
            osVersion: osVersion,
            deviceModel: deviceModel,
            exceptionType: exceptionType,
            exceptionCode: exceptionCode,
            threads: threads,
            binaryImages: binaryImages
        )
    }
}

enum KSCrashParseError: LocalizedError {
    case invalidJSON(String)

    var errorDescription: String? {
        switch self {
        case .invalidJSON(let msg): return "Invalid KSCrash JSON: \(msg)"
        }
    }
}
