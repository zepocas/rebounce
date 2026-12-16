import AudioConverterCore
import SwiftUI

struct QueueRow: View {
    let job: ConversionStore.Job
    let reveal: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(job.input.lastPathComponent)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if case .failed(let message) = job.status {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .lineLimit(2)
                        .help(message)
                } else if let info = job.info {
                    Text(info.summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            badge
            Button(action: reveal) { Image(systemName: "magnifyingglass.circle") }
                .buttonStyle(.borderless)
                .help("Reveal in Finder")
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder private var badge: some View {
        switch job.status {
        case .queued: pill("Queued", .secondary)
        case .converting:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                pill("Converting", .blue)
            }
        case .done: pill("Done", .green)
        case .failed: pill("Error", .red)
        case .cancelled: pill("Cancelled", .orange)
        }
    }

    private func pill(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}
