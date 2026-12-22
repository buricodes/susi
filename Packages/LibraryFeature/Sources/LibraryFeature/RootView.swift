import CoreModels
import SwiftUI

public struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var navigator = Navigator()

    public init() {}

    public var body: some View {
        HStack(spacing: 0) {
            SidebarView().frame(width: 264).padding(Glass.windowMargin)
            page.frame(maxWidth: .infinity, maxHeight: .infinity)
                .id(pageID)
                .transition(.opacity.combined(with: .offset(y: 10)))
                .animation(Glass.motion, value: pageID)
        }
        .overlay { DialogHost() }
        .font(Glass.body)
        .foregroundStyle(Glass.ink)
        .tint(Glass.accent)
        .environment(navigator)
        .environment(\.colorScheme, .dark)
        .background(Wallpaper())
        .ignoresSafeArea()
        .task { await model.load() }
    }

    private var pageID: String {
        "\(navigator.section)-\(navigator.openGame?.rawValue ?? "")"
    }

    private var openEntry: LibraryEntry? {
        guard [.library, .installed, .developer].contains(navigator.section), let game = navigator.openGame else {
            return nil
        }
        return model.entries.first { $0.id == game }
    }

    @ViewBuilder
    private var page: some View {
        switch navigator.section {
        case .library, .installed, .developer:
            if let entry = openEntry {
                GamePage(entry: entry)
            } else if navigator.section == .installed {
                InstalledPage()
            } else if navigator.section == .developer {
                DeveloperPage()
            } else {
                LibraryPage()
            }
        case .runtimes: SectionPage(title: navigator.section.title) { RuntimesPage() }
        case .diagnostics: SectionPage(title: navigator.section.title) { DiagnosticsPage() }
        case .preferences: SectionPage(title: navigator.section.title) { PreferencesPage() }
        }
    }
}

private struct SectionPage<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(title).font(Glass.heading(26)).frame(height: 44)
            content.frame(maxHeight: .infinity, alignment: .top)
        }
        .padding(EdgeInsets(top: 22, leading: 14, bottom: 24, trailing: 30))
    }
}
