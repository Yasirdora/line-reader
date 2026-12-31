import SwiftUI

/// Every voice on this Mac: Siri and the favourites first, the rest by accent.
struct VoiceSidebar: View {
    @Environment(Studio.self) private var studio
    @State private var search = ""
    @State private var open: Set<String> = []

    var body: some View {
        @Bindable var studio = studio
        List(selection: $studio.selection) {
            if search.isEmpty {
                Section("Siri") { rows(studio.siri) }
                Section("Favourites") { rows(studio.favouriteVoices) }
                ForEach(VoiceLibrary.sections(of: studio.voices, language: studio.language)) { section in
                    Section("\(section.title) (\(section.voices.count))", isExpanded: isOpen(section.title)) { rows(section.voices) }
                }
            } else {
                rows(VoiceLibrary.matches(search, in: studio.voices))
            }
        }
        .searchable(text: $search, placement: .sidebar, prompt: "Search voices")
        .overlay {
            if !search.isEmpty, VoiceLibrary.matches(search, in: studio.voices).isEmpty {
                ContentUnavailableView.search(text: search)
            }
        }
        .safeAreaBar(edge: .bottom) {
            Picker("Language", selection: $studio.language) {
                Text("All languages").tag(VoiceLibrary.allLanguages)
                Divider()
                ForEach(VoiceLibrary.languages(in: studio.voices), id: \.code) { Text($0.name).tag($0.code) }
            }
            .padding()
        }
    }

    /// A favourite also stands in its accent group; both rows select the same voice.
    private func rows(_ voices: [Voice]) -> some View {
        ForEach(voices) { VoiceRow(voice: $0).tag($0.id) }
    }

    private func isOpen(_ title: String) -> Binding<Bool> {
        Binding { open.contains(title) } set: { isOpen in
            if isOpen { open.insert(title) } else { open.remove(title) }
        }
    }
}

struct VoiceRow: View {
    @Environment(Studio.self) private var studio
    let voice: Voice

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(voice.displayName)
                Text("\(voice.accent) · \(voice.kind.label)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if studio.speaking?.voice == voice {
                Image(systemName: "speaker.wave.2.fill").accessibilityLabel("Speaking now")
            }
            if studio.refused.contains(voice.id) {
                Image(systemName: "exclamationmark.triangle").accessibilityLabel("Was not available")
                    .help("The Mac refused this voice the last time")
            }
            if voice.kind != .siri { star }
        }
    }

    private var star: some View {
        let isFavourite = studio.isFavourite(voice)
        return Button(isFavourite ? "Remove from Favourites" : "Add to Favourites", systemImage: isFavourite ? "star.fill" : "star") {
            studio.toggleFavourite(voice)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .help(isFavourite ? "Remove from Favourites" : "Add to Favourites")
    }
}

#Preview {
    NavigationSplitView { VoiceSidebar() } detail: { Text("Work area") }
        .environment(Studio())
}
