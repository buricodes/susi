import SwiftUI

struct ShelfPage<Accessory: View>: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let title: String
    let subtitle: String
    let items: [LibraryItem]
    let empty: LibraryMessage
    @ViewBuilder let accessory: Accessory

    var body: some View {
        let shown = LibraryQuery(sort: navigator.query.sort, text: navigator.query.text)
            .apply(to: items) { model.activity(of: $0).kind }
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                LibraryHeader(title: title) { accessory }
                Text(subtitle).foregroundStyle(Glass.muted)
                if items.isEmpty {
                    empty
                } else {
                    HStack(spacing: 8) {
                        Text("Showing \(shown.count) of \(items.count)").font(.system(size: 13))
                            .foregroundStyle(Glass.muted)
                        Spacer()
                        GlassIconButton(icon: .grid, help: "Icons", isSelected: navigator.layout == .icons) {
                            navigator.layout = .icons
                        }
                        GlassIconButton(icon: .list, help: "Details", isSelected: navigator.layout == .list) {
                            navigator.layout = .list
                        }
                    }
                    if navigator.layout == .icons {
                        LibraryGrid(items: shown)
                    } else {
                        LibraryList(items: shown)
                    }
                }
            }
            .padding(EdgeInsets(top: 22, leading: 14, bottom: 30, trailing: 30))
        }
        .scrollIndicators(.hidden)
    }
}

struct InstalledPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        let items = LibraryItem.installed(model.entries, epic: model.epicGames)
        if items.isEmpty {
            ShelfPage(
                title: "Installed", subtitle: "Games on this Mac, ready to play.", items: items,
                empty: LibraryMessage(
                    title: "Nothing installed yet",
                    text: "Install a game from your library and it appears here.", action: "Go to Library"
                ) { navigator.show(.library) }
            ) { EmptyView() }
        } else {
            InstalledShowcase(items: LibraryQuery().apply(to: items) { model.activity(of: $0).kind })
        }
    }
}

struct DeveloperPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        ShelfPage(
            title: "Developer",
            subtitle: "Windows programs added by hand, such as test programs and games from outside a store.",
            items: LibraryItem.developer(model.entries),
            empty: LibraryMessage(
                title: "Nothing added by hand", text: "Add a Windows program you already have on this Mac.",
                action: "Add Game…"
            ) { navigator.dialog = .addGame }
        ) {
            Button {
                navigator.dialog = .addGame
            } label: {
                Label("Add Game", systemImage: "plus")
            }
            .buttonStyle(GlassButtonStyle(isPrimary: true, height: 40))
            .keyboardShortcut("n")
        }
    }
}
