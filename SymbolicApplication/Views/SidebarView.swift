import SwiftUI

struct SidebarView: View {
    @Binding var selectedItem: NavigationItem?

    var body: some View {
        List(NavigationItem.allCases, id: \.self, selection: $selectedItem) { item in
            Label(item.rawValue, systemImage: item.icon)
                .tag(item)
        }
        .listStyle(.sidebar)
        .navigationTitle("Symbolicate")
    }
}
