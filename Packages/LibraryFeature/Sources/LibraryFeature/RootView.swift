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

    private var openItem: LibraryItem? {
        guard [.library, .installed, .apps, .developer].contains(navigator.section), let page = navigator.openGame
        else {
            return nil
        }
        return LibraryItem.all(model.entries, notInstalled: model.uninstalledSteamGames, epic: model.epicGames)
            .first { $0.pageID == page }
    }

    @ViewBuilder
    private var page: some View {
        switch navigator.section {
        case .library, .installed, .apps, .developer:
            if let item = openItem {
                ItemPage(item: item) { BackButton() }
            } else if navigator.section == .installed {
                InstalledPage()
            } else if navigator.section == .apps {
                AppsPage()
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
        .padding(
            EdgeInsets(
                top: Glass.pageInsets.top, leading: Glass.pageInsets.leading, bottom: 0,
                trailing: Glass.pageInsets.trailing))
    }
}
