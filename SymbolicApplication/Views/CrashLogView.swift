import SwiftUI
import UniformTypeIdentifiers

struct CrashLogView: View {
    @ObservedObject var viewModel: CrashLogViewModel
    @EnvironmentObject var symbolManager: SymbolManager

    @State private var showFileImporter = false
    @State private var showDSYMImporter = false

    var body: some View {
        HSplitView {
            // Left: Input panel
            inputPanel
                .frame(minWidth: 400)

            // Right: Output panel
            outputPanel
                .frame(minWidth: 400)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Input Panel

    private var inputPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Toolbar
            HStack {
                Text("Crash Report Input")
                    .font(.headline)

                Spacer()

                Button(action: { showFileImporter = true }) {
                    Label("Open File", systemImage: "doc.badge.plus")
                }

                Button(action: pasteFromClipboard) {
                    Label("Paste", systemImage: "doc.on.clipboard")
                }

                Button(action: {
                    viewModel.rawInput = ""
                    viewModel.parsedReport = nil
                    viewModel.inputFileName = nil
                    viewModel.errorMessage = nil
                }) {
                    Label("Clear", systemImage: "trash")
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            Divider()

            if let fileName = viewModel.inputFileName {
                HStack {
                    Label(fileName, systemImage: "doc.text")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.vertical, 4)
                .background(Color(nsColor: .controlBackgroundColor))
            }

            // Text editor for crash log
            TextEditor(text: $viewModel.rawInput)
                .font(.system(.caption, design: .monospaced))
                .onChange(of: viewModel.rawInput) {
                    viewModel.parseInput()
                }

            Divider()

            // dSYM & Symbol set controls
            VStack(alignment: .leading, spacing: 8) {
                // dSYM files
                HStack {
                    Text("dSYM Files")
                        .font(.subheadline.bold())
                    Spacer()
                    Button(action: { showDSYMImporter = true }) {
                        Label("Add dSYM", systemImage: "plus")
                            .font(.caption)
                    }
                }

                if viewModel.selectedDSYMPaths.isEmpty {
                    Text("No dSYM files added")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(viewModel.selectedDSYMPaths.enumerated()), id: \.offset) { index, url in
                        HStack {
                            Image(systemName: "doc.zipper")
                            Text(url.lastPathComponent)
                                .font(.caption)
                                .lineLimit(1)
                            Spacer()
                            Button(action: { viewModel.removeDSYM(at: index) }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider()

                // System symbols picker
                HStack {
                    Text("System Symbols")
                        .font(.subheadline.bold())
                    Spacer()
                }

                if symbolManager.downloadedSymbols.isEmpty {
                    Text("No system symbols downloaded")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Picker("Symbol Set", selection: $viewModel.selectedSymbolSet) {
                        Text("None").tag(nil as SymbolInfo?)
                        ForEach(symbolManager.downloadedSymbols) { symbol in
                            Text(symbol.displayName).tag(Optional(symbol))
                        }
                    }
                    .labelsHidden()
                }

                // Symbolicate button
                HStack {
                    Button(action: {
                        Task { await viewModel.symbolicate() }
                    }) {
                        HStack {
                            if viewModel.isSymbolicating {
                                ProgressView()
                                    .controlSize(.small)
                            }
                            Text(viewModel.isSymbolicating ? "Symbolicating..." : "Symbolicate")
                        }
                    }
                    .disabled(viewModel.parsedReport == nil || viewModel.isSymbolicating)
                    .keyboardShortcut(.return, modifiers: .command)
                }
            }
            .padding()
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.json, .plainText, .init(filenameExtension: "crash")!, .init(filenameExtension: "ips")!],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                viewModel.importFile(url: url)
            }
        }
        .fileImporter(
            isPresented: $showDSYMImporter,
            allowedContentTypes: [.directory, .init(filenameExtension: "dSYM")!],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                urls.forEach { viewModel.addDSYM(url: $0) }
            }
        }
    }

    // MARK: - Output Panel

    private var outputPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Symbolicated Output")
                    .font(.headline)

                Spacer()

                if viewModel.parsedReport != nil {
                    Button(action: copyToClipboard) {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            Divider()

            if let error = viewModel.errorMessage {
                VStack {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .padding()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            } else if let report = viewModel.parsedReport {
                SymbolicatedOutputView(report: report)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "ladybug")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                    Text("Paste or open a crash report to begin")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    // MARK: - Actions

    private func pasteFromClipboard() {
        if let string = NSPasteboard.general.string(forType: .string) {
            viewModel.rawInput = string
            viewModel.inputFileName = nil
            viewModel.parseInput()
        }
    }

    private func copyToClipboard() {
        guard let report = viewModel.parsedReport else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(report.formattedOutput, forType: .string)
    }
}
