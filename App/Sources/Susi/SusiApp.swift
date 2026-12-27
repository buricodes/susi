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
                .frame(minWidth: 1000, minHeight: 640)
                .onAppear { NSApplication.shared.activate() }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1280, height: 800)
        .commands {
            CommandGroup(replacing: .help) {
                Button("Welcome to Susi") { model.showWelcome() }
            }
        }
        Settings {
            PreferencesWindow()
                .environment(model)
        }
    }
}
