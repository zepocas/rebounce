import AudioConverterCore
import SwiftUI

struct ContentView: View {
    // Plain @Observable store instead of @State: the SwiftUI macros need Xcode's plugin.
    @Bindable private var store = ConversionStore.shared

    var body: some View {
        VStack(spacing: 0) {
            ControlsBar(store: store)
            Divider()
            queue
            Divider()
            footer
        }
        .dropDestination(for: URL.self) { urls, _ in
            store.add(urls)
            return !urls.isEmpty
        } isTargeted: {
            store.isDropTargeted = $0
        }
    }

    @ViewBuilder private var queue: some View {
        ZStack {
            if store.jobs.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "waveform").font(.system(size: 40))
                    Text("Drop audio files or folders here").foregroundStyle(.secondary)
                }
            } else {
                List(store.jobs) { job in
                    QueueRow(job: job) { store.reveal(job) }
                }
                .listStyle(.inset)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay {
            if store.isDropTargeted {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(.tint, style: StrokeStyle(lineWidth: 2, dash: [6]))
                    .padding(6)
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 4) {
            DisclosureGroup("Command preview", isExpanded: $store.showCommandPreview) {
                Text(store.commandPreview)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Text("afconvert ✓   ffmpeg \(store.router.ffmpegAvailable ? "✓" : "— not found")")
                .font(.caption2.monospaced())
                .foregroundStyle(.tertiary)
        }
        .padding(10)
    }
}
