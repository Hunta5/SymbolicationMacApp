import SwiftUI

@main
struct SymbolicApplicationApp: App {
    @StateObject private var symbolManager = SymbolManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(symbolManager)
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 1100, height: 750)
    }
}
