import SwiftUI

struct RootView: View {
    @Environment(Studio.self) private var studio

    var body: some View {
        NavigationSplitView {
            VoiceSidebar()
                .navigationSplitViewColumnWidth(min: SidebarWidth.smallest, ideal: SidebarWidth.ideal, max: SidebarWidth.largest)
        } detail: {
            WorkArea()
                .navigationTitle("Line Reader")
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Menu("Compare", systemImage: "rectangle.stack") { CompareButtons(studio: studio) }
                            .labelStyle(.titleAndIcon)
                            .help("Hear this text in several voices or feelings, one after another")
                    }
                }
        }
    }
}

#Preview {
    RootView().environment(Studio())
}
