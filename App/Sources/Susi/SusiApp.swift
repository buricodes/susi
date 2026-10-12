import AppKit
import LibraryFeature
import SwiftUI

@main
struct SusiApp: App {
    static let fallbackBundleIdentifier = "dev.susi.app"

    @State private var model = AppModel(
        environment: .standard(bundleIdentifier: Bundle.main.bundleIdentifier ?? fallbackBundleIdentifier))

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .frame(minWidth: 900, minHeight: 560)
                .onAppear { NSApplication.shared.activate() }
        }
        Settings {
            SettingsView()
                .environment(model)
        }
    }
}
