import AudioConverterCore
import SwiftUI

struct ControlsBar: View {
    @Bindable var store: ConversionStore

    var body: some View {
        HStack(spacing: 12) {
            Picker("Format", selection: $store.settings.format) {
                ForEach(store.router.availableFormats) { Text($0.displayName).tag($0) }
            }
            .frame(maxWidth: 190)

            Picker("Rate", selection: $store.settings.sampleRate) {
                ForEach(SampleRate.allCases) { Text($0.displayName).tag($0) }
            }
            .frame(maxWidth: 160)

            Picker("Channels", selection: $store.settings.channels) {
                ForEach(ChannelMode.allCases) { Text($0.displayName).tag($0) }
            }
            .frame(maxWidth: 160)

            Menu {
                Button("Same folder as source") { store.settings.outputDirectory = nil }
                Button("Choose folder…") { store.chooseOutputFolder() }
            } label: {
                Label(store.settings.outputDirectory?.lastPathComponent ?? "Same folder", systemImage: "folder")
            }
            .fixedSize()

            Spacer()

            Menu {
                Toggle("Auto-clear completed items", isOn: $store.autoClearCompleted)
                Toggle("Play sound when finished", isOn: $store.playCompletionSound)
                Toggle("Always use FFmpeg", isOn: ffmpegOnly)
                    .disabled(!store.router.ffmpegAvailable)
            } label: {
                Image(systemName: "gearshape")
            }
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Options")

            Button("Add…") { store.presentAddPanel() }
            Button("Clear") { store.clear() }
                .disabled(store.jobs.isEmpty || store.isRunning)

            if store.isRunning {
                Button("Stop", role: .cancel) { store.stop() }
            } else {
                Button("Convert") { store.convert() }
                    .buttonStyle(.borderedProminent)
                    .disabled(store.pendingCount == 0)
            }
        }
        .padding(10)
    }

    private var ffmpegOnly: Binding<Bool> {
        Binding(
            get: { store.settings.enginePreference == .ffmpeg },
            set: { store.settings.enginePreference = $0 ? .ffmpeg : .auto }
        )
    }
}
