import SwiftUI

/// The text, how it is read, and the one main button.
struct WorkArea: View {
    @Environment(Studio.self) private var studio

    var body: some View {
        @Bindable var studio = studio
        VStack(alignment: .leading, spacing: Spacing.group) {
            VStack(alignment: .leading) {
                TextEditor(text: $studio.text)
                    .font(.title3)
                    .accessibilityLabel("Text to read")
                HStack {
                    Menu("Sample Lines") {
                        ForEach(Feeling.allCases) { feeling in
                            Button("\(feeling.name) – \(feeling.sampleAuthor)") { studio.useSampleLine(feeling) }
                        }
                    }
                    .fixedSize()
                    Spacer()
                    if let voice = studio.voice {
                        Text("\(voice.displayName) · \(voice.accent)")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            DeliveryControls()
            BottomBar()
        }
        .padding()
    }
}

/// The five feelings and the four numbers behind them.
struct DeliveryControls: View {
    @Environment(Studio.self) private var studio

    var body: some View {
        @Bindable var studio = studio
        let ignoresPitch = studio.voice?.ignoresPitch == true
        VStack(alignment: .leading) {
            HStack {
                Text("Feeling").font(.headline)
                Spacer()
                if studio.feeling == nil { Text("Custom").foregroundStyle(.secondary) }
            }
            Picker("Feeling", selection: shownFeeling) {
                ForEach(Feeling.allCases) { Text($0.name).tag(Optional($0)) }
            }
            .pickerStyle(.segmented)
            .buttonSizing(.flexible)
            .labelsHidden()

            Grid(alignment: .leading) {
                NumberSlider(title: "Speed", value: $studio.delivery.speed, range: 0.5...1.5, step: 0.01,
                             shown: "\(studio.delivery.speed.formatted(.number.precision(.fractionLength(2))))×")
                NumberSlider(title: "Volume", value: $studio.delivery.volume, range: Delivery.quietest...1, step: 0.01,
                             shown: studio.delivery.volume.formatted(.percent.precision(.fractionLength(0))))
                NumberSlider(title: "Pause between sentences", value: $studio.delivery.pause, range: 0...2, step: 0.05,
                             shown: "\(studio.delivery.pause.formatted(.number.precision(.fractionLength(2)))) s")
                NumberSlider(title: "Pitch", value: $studio.delivery.pitch, range: 0.5...2, step: 0.01,
                             shown: ignoresPitch ? "Not used by this voice" : studio.delivery.pitch.formatted(.number.precision(.fractionLength(2))))
                    .disabled(ignoresPitch)
            }
        }
        .disabled(studio.isBusy)
    }

    /// While feelings are compared, the strip follows the one being read.
    private var shownFeeling: Binding<Feeling?> {
        Binding { studio.speaking.map(\.feeling) ?? studio.feeling } set: { studio.feeling = $0 }
    }
}

private struct NumberSlider: View {
    let title: LocalizedStringKey
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let shown: String

    var body: some View {
        GridRow {
            Text(title)
            // Rounded here rather than with `step:`, which would draw a tick mark for every value.
            Slider(value: Binding { value } set: { value = ($0 / step).rounded() * step }, in: range) { Text(title) }
                .labelsHidden()
            Text(shown)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .gridColumnAlignment(.trailing)
        }
    }
}

/// What is happening, Save, and Speak, which turns into Stop.
struct BottomBar: View {
    @Environment(Studio.self) private var studio

    var body: some View {
        HStack {
            Text(studio.status.text)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            statusButton
            Spacer()
            Button("Save Recording") { Task { await studio.save() } }
                .disabled(!studio.canSave)
            if studio.isBusy {
                Button("Stop", systemImage: "stop.fill") { studio.stop() }
                    .buttonStyle(.borderedProminent)
                    .help("Stop reading (Esc)")
            } else {
                Button("Speak", systemImage: "play.fill") { studio.speak() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!studio.canSpeak)
                    .help("Read the text aloud (⌘Return)")
            }
        }
    }

    @ViewBuilder private var statusButton: some View {
        switch studio.status.action {
        case .useSamantha: Button("Use Samantha") { studio.useSamantha() }
        case .showInFinder(let file): Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([file]) }
        case .dismissLicenceNote: Button("OK") { studio.dismissLicenceNote() }
        case .loadVoices: Button("Try Again") { Task { await studio.loadVoices() } }
        case nil: EmptyView()
        }
    }
}

#Preview {
    WorkArea().environment(Studio())
}
