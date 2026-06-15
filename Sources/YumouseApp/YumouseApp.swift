import SwiftUI
import YumouseCore

@main
struct YumouseApp: App {
    var body: some Scene {
        WindowGroup("Yumouse") {
            ContentView(library: .live(helperURL: helperURL))
                .frame(minWidth: 920, minHeight: 620)
        }
    }

    private var helperURL: URL {
        Bundle.main.bundleURL
            .appendingPathComponent("Contents", isDirectory: true)
            .appendingPathComponent("Helpers", isDirectory: true)
            .appendingPathComponent("YumouseHelper")
    }
}
