import CoreModels
import SwiftUI

public struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var navigator = Navigator()

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            RetroTitleBar(title: windowTitle)
            RetroMenuBar().zIndex(1)
            LibraryToolbar()
            HStack(alignment: .top, spacing: 8) {
                SidebarView().frame(width: 200)
                page.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(8)
            RetroStatusBar()
        }
        .padding(3)
        .bevelled(.raised)
        .overlay { menuLayer }
        .overlay { DialogHost() }
        .coordinateSpace(.named(RetroMenuBar.coordinateSpace))
        .font(Retro.body)
        .foregroundStyle(Retro.ink)
        .tint(Retro.teal)
        .environment(navigator)
        .environment(\.colorScheme, .light)
        .background(Retro.desk)
        .ignoresSafeArea()
        .task { await model.load() }
    }

    private var openEntry: LibraryEntry? {
        guard navigator.section == .library, let game = navigator.openGame else {
            return nil
        }
        return model.entries.first { $0.id == game }
    }

    private var windowTitle: String {
        openEntry?.displayName ?? navigator.section.title
    }

    @ViewBuilder
    private var page: some View {
        switch navigator.section {
        case .library:
            if let entry = openEntry {
                GamePage(entry: entry)
            } else {
                LibraryPage()
            }
        case .runtimes: RuntimesPage()
        case .diagnostics: DiagnosticsPage()
        case .preferences: PreferencesPage()
        }
    }

    @ViewBuilder
    private var menuLayer: some View {
        if let menu = navigator.openMenu {
            let frame = navigator.menuFrames[menu] ?? .zero
            ZStack(alignment: .topLeading) {
                Color.clear.contentShape(Rectangle()).onTapGesture { navigator.openMenu = nil }
                RetroMenuDropdown(items: MenuContents(model: model, navigator: navigator).items(for: menu))
                    .offset(x: frame.minX, y: frame.maxY)
            }
        }
    }
}
