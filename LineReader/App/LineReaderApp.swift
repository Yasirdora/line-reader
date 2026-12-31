import SwiftUI

@main
struct LineReaderApp: App {
    @State private var studio = Studio()

    var body: some Scene {
        Window("Line Reader", id: "main") {
            RootView()
                .environment(studio)
                .frame(minWidth: WindowSize.smallest.width, minHeight: WindowSize.smallest.height)
                .task { await studio.loadVoices() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    studio.close()
                }
        }
        .defaultSize(WindowSize.opening)
        .commands { SpeechCommands(studio: studio) }
    }
}

/// Every action of the window, with its shortcut.
struct SpeechCommands: Commands {
    let studio: Studio

    var body: some Commands {
        CommandGroup(replacing: .saveItem) {
            Button("Save Recording") { Task { await studio.save() } }
                .keyboardShortcut("s")
                .disabled(!studio.canSave)
        }
        CommandMenu("Speech") {
            Button("Speak") { studio.speak() }
                .keyboardShortcut(.return)
                .disabled(!studio.canSpeak)
            Button("Stop") { studio.stop() }
                .keyboardShortcut(.escape, modifiers: [])
                .disabled(!studio.isBusy)
            Divider()
            CompareButtons(studio: studio)
        }
        CommandGroup(replacing: .help) {
            Button("About These Voices") { studio.showLicenceNote() }
                .disabled(studio.isBusy)
        }
    }
}

/// The two comparisons, in the toolbar and in the menu bar.
struct CompareButtons: View {
    let studio: Studio

    var body: some View {
        Button("Favourite Voices") { studio.compareFavourites() }
            .disabled(!studio.canSpeak)
        Button("All Five Feelings") { studio.compareFeelings() }
            .disabled(!studio.canSpeak)
    }
}
