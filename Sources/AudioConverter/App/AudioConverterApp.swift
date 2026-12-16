import SwiftUI

@main
struct AudioConverterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 760, minHeight: 380)
        }
        .windowResizability(.contentMinSize)
    }
}
