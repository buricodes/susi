import SwiftUI

struct DeveloperPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        let items = LibraryItem.developer(model.entries)
        let shown = LibraryQuery(sort: navigator.query.sort, text: navigator.query.text)
            .apply(to: items) { model.activity(of: $0).kind }
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                LibraryHeader(title: "Developer") {
                    Button {
                        navigator.dialog = .addGame
                    } label: {
                        Label("Add Game", systemImage: "plus")
                    }
                    .buttonStyle(GlassButtonStyle(isPrimary: true, height: 40))
                    .keyboardShortcut("n")
                }
                Text("Windows programs added by hand, such as test programs and games from outside a store.")
                    .foregroundStyle(Glass.muted)
                if items.isEmpty {
                    LibraryMessage(
                        title: "Nothing added by hand", text: "Add a Windows program you already have on this Mac.",
                        action: "Add Game…"
                    ) { navigator.dialog = .addGame }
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
