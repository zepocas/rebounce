import SwiftUI

@main
struct AudioConverterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    private let store = ConversionStore.shared

    var body: some Scene {
        // Window (not WindowGroup) so opening files from the Dock reuses this window.
        Window("Audio Converter", id: "main") {
            ContentView()
                .frame(minWidth: 760, minHeight: 380)
        }
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Add Files…") { store.presentAddPanel() }
                    .keyboardShortcut("o")
            }
            CommandMenu("Queue") {
                Button("Convert") { store.convert() }
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(store.isRunning || store.pendingCount == 0)
                Button("Clear Queue") { store.clear() }
                    .keyboardShortcut(.delete, modifiers: .command)
                    .disabled(store.isRunning || store.jobs.isEmpty)
            }
        }
    }
}
