import SwiftUI

enum NavigationItem: String, Hashable, CaseIterable {
    case downloadSymbols = "Download Symbols"
    case symbolLibrary = "Symbol Library"
    case symbolicateCrash = "Symbolicate Crash"

    var icon: String {
        switch self {
        case .downloadSymbols: return "arrow.down.circle"
        case .symbolLibrary: return "folder"
        case .symbolicateCrash: return "ladybug"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var symbolManager: SymbolManager
    @State private var selectedItem: NavigationItem? = .symbolicateCrash

    var body: some View {
        NavigationSplitView {
            SidebarView(selectedItem: $selectedItem)
        } detail: {
            switch selectedItem {
            case .downloadSymbols:
                SymbolDownloadView(viewModel: SymbolDownloadViewModel(symbolManager: symbolManager))
            case .symbolLibrary:
                SymbolLibraryView()
            case .symbolicateCrash:
                CrashLogView(viewModel: CrashLogViewModel(symbolManager: symbolManager))
            case nil:
                Text("Select an item from the sidebar")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 300)
    }
}
