import Foundation
import SwiftUI

@MainActor
class SymbolDownloadViewModel: ObservableObject {
    @Published var devices: [DeviceInfo] = DeviceInfo.commonDevices
    @Published var selectedDevice: DeviceInfo?
    @Published var iosVersion: String = ""
    @Published var isDownloading = false
    @Published var downloadOutput: String = ""
    @Published var errorMessage: String?
    @Published var downloadComplete = false

    let ipswService = IPSWService()
    let symbolManager: SymbolManager

    init(symbolManager: SymbolManager) {
        self.symbolManager = symbolManager
        self.selectedDevice = devices.first
    }

    var canDownload: Bool {
        selectedDevice != nil && !iosVersion.isEmpty && !isDownloading
    }

    func startDownload() async {
        guard let device = selectedDevice else { return }

        isDownloading = true
        downloadOutput = ""
        errorMessage = nil
        downloadComplete = false

        let outputDir = symbolManager.symbolsDirectory(
            device: device.product,
            version: iosVersion
        ).path

        // Create output directory
        try? FileManager.default.createDirectory(
            atPath: outputDir,
            withIntermediateDirectories: true
        )

        downloadOutput += "Starting download...\n"
        downloadOutput += "Device: \(device.product) (\(device.description))\n"
        downloadOutput += "iOS Version: \(iosVersion)\n"
        downloadOutput += "Output: \(outputDir)\n\n"

        do {
            try await ipswService.downloadSymbols(
                device: device.product,
                version: iosVersion,
                outputDir: outputDir
            ) { [weak self] progress in
                Task { @MainActor in
                    self?.downloadOutput += progress
                }
            }

            symbolManager.addSymbolSet(
                device: device.product,
                version: iosVersion,
                path: outputDir
            )
            downloadOutput += "\nDownload complete!\n"
            downloadComplete = true
        } catch {
            errorMessage = error.localizedDescription
            downloadOutput += "\nError: \(error.localizedDescription)\n"
        }

        isDownloading = false
    }
}
