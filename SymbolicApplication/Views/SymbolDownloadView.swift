import SwiftUI

struct SymbolDownloadView: View {
    @ObservedObject var viewModel: SymbolDownloadViewModel

    @State private var searchText = ""

    var filteredDevices: [DeviceInfo] {
        if searchText.isEmpty { return viewModel.devices }
        return viewModel.devices.filter {
            $0.description.localizedCaseInsensitiveContains(searchText) ||
            $0.product.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 16) {
                Text("Download System Symbols")
                    .font(.title2.bold())

                // Device picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("iPhone Model")
                        .font(.headline)

                    Picker("Device", selection: $viewModel.selectedDevice) {
                        ForEach(filteredDevices) { device in
                            Text("\(device.description) (\(device.product))")
                                .tag(Optional(device))
                        }
                    }
                    .labelsHidden()
                }

                // iOS Version
                VStack(alignment: .leading, spacing: 8) {
                    Text("iOS Version")
                        .font(.headline)

                    HStack {
                        TextField("e.g. 17.0, 18.1, 26.3.1", text: $viewModel.iosVersion)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 300)
                    }
                }

                // Download button
                HStack {
                    Button(action: {
                        Task { await viewModel.startDownload() }
                    }) {
                        HStack {
                            if viewModel.isDownloading {
                                ProgressView()
                                    .controlSize(.small)
                            }
                            Text(viewModel.isDownloading ? "Downloading..." : "Download Symbols")
                        }
                    }
                    .disabled(!viewModel.canDownload)
                    .keyboardShortcut(.return, modifiers: .command)

                    if viewModel.downloadComplete {
                        Label("Complete", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                }

                if let error = viewModel.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .font(.caption)
                }
            }
            .padding()

            Divider()

            // Download output
            ScrollViewReader { proxy in
                ScrollView {
                    Text(viewModel.downloadOutput.isEmpty ? "Download output will appear here..." : viewModel.downloadOutput)
                        .font(.system(.body, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .textSelection(.enabled)
                        .id("output")
                }
                .background(Color(nsColor: .textBackgroundColor))
                .onChange(of: viewModel.downloadOutput) {
                    proxy.scrollTo("output", anchor: .bottom)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
