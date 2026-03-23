import Foundation

// MARK: - KSCrash JSON Codable Models

struct KSCrashJSON: Codable {
    let crash: KSCrashCrash?
    let system: KSCrashSystem?
    let report: KSCrashReportMeta?
    let binary_images: [KSCrashBinaryImage]?

    enum CodingKeys: String, CodingKey {
        case crash, system, report, binary_images
    }
}

struct KSCrashCrash: Codable {
    let error: KSCrashError?
    let threads: [KSCrashThread]?
}

struct KSCrashThread: Codable {
    let index: Int?
    let crashed: Bool?
    let current_thread: Bool?
    let name: String?
    let backtrace: KSCrashBacktrace?
}

struct KSCrashBacktrace: Codable {
    let contents: [KSCrashFrame]?
}

struct KSCrashFrame: Codable {
    let instruction_addr: UInt64?
    let object_name: String?
    let object_addr: UInt64?
    let symbol_name: String?
    let symbol_addr: UInt64?
}

struct KSCrashError: Codable {
    let type: String?
    let mach: KSCrashMachError?
    let signal: KSCrashSignalError?
    let nsexception: KSCrashNSException?
    let reason: String?
}

struct KSCrashMachError: Codable {
    let exception_name: String?
    let code_name: String?
    let exception: Int?
    let code: Int?
    let subcode: Int?
}

struct KSCrashSignalError: Codable {
    let name: String?
    let signal: Int?
    let code: Int?
}

struct KSCrashNSException: Codable {
    let name: String?
    let userInfo: String?
}

struct KSCrashSystem: Codable {
    let system_name: String?
    let system_version: String?
    let machine: String?
    let process_name: String?
    let CFBundleIdentifier: String?
    let CFBundleVersion: String?
    let CFBundleShortVersionString: String?
    let cpu_arch: String?
}

struct KSCrashReportMeta: Codable {
    let id: String?
    let timestamp: Double?
    let process_name: String?
}

struct KSCrashBinaryImage: Codable {
    let image_addr: UInt64?
    let image_size: UInt64?
    let name: String?
    let uuid: String?
    let cpu_type: Int?
    let cpu_subtype: Int?
    let major_version: Int?
    let minor_version: Int?
    let revision_version: Int?
}
