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
                        LayoutButtons()
                    }
                    if navigator.layout == .icons {
                        LibraryGrid(items: shown)
                    } else {
                        LibraryList(items: shown)
                    }
                }
            }
            .padding(Glass.pageInsets)
        }
        .scrollIndicators(.hidden)
    }
}

struct AppsPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        ShelfPage(
            title: "Apps", subtitle: "Windows apps on this Mac. If an app has a Mac version, use that instead.",
            items: LibraryItem.apps(model.entries),
            empty: LibraryMessage(
                title: "No apps yet", text: "Choose a Windows installer, or an app you already have on this Mac.",
                action: "Add App…"
            ) { navigator.dialog = .add(.app) }
        ) { AddProgramButton(kind: .app) }
    }
}

private struct AddProgramButton: View {
    @Environment(Navigator.self) private var navigator
    let kind: ProgramKind

    var body: some View {
        Button {
            navigator.dialog = .add(kind)
        } label: {
            Label(kind.addTitle, systemImage: "plus")
        }
        .buttonStyle(GlassButtonStyle(isPrimary: true, height: 40))
        .keyboardShortcut("n")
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
            ) { navigator.dialog = .add(.game) }
        ) { AddProgramButton(kind: .game) }
    }
}
