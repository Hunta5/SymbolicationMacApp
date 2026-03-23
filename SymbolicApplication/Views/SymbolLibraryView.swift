import SwiftUI

struct SymbolLibraryView: View {
    @EnvironmentObject var symbolManager: SymbolManager

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Downloaded Symbol Sets")
                .font(.title2.bold())
                .padding()

            Divider()

            if symbolManager.downloadedSymbols.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "folder.badge.questionmark")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                    Text("No symbol sets downloaded yet")
                        .foregroundStyle(.secondary)
                    Text("Go to \"Download Symbols\" to download system symbols.")
                        .foregroundStyle(.tertiary)
                        .font(.caption)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(symbolManager.downloadedSymbols) { symbol in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: "cpu")
                                Text(symbol.displayName)
                                    .font(.headline)
                            }
                            Text(symbol.directoryPath)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text("Downloaded: \(symbol.downloadDate.formatted())")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 4)
                        .contextMenu {
                            Button("Show in Finder") {
                                NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: symbol.directoryPath)
                            }
                            Divider()
                            Button("Delete", role: .destructive) {
                                try? symbolManager.deleteSymbols(symbol)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
