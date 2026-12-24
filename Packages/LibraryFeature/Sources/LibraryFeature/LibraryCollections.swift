import CoreModels
import SwiftUI

struct LibraryGrid: View {
    let items: [LibraryItem]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 178), spacing: 16)], spacing: 24) {
            ForEach(items) { item in
                WideCard(item: item).transition(Glass.appear)
            }
        }
        .animation(Glass.motion, value: items.map(\.id))
    }
}

struct LibraryList: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let items: [LibraryItem]

    var body: some View {
        VStack(spacing: 0) {
            columns(
                sortHeader("Name", sort: .name), sortHeader("Status", sort: .status), GlassColumnHeader(title: "Store"),
                GlassColumnHeader(title: "Graphics"), padding: 0
            )
            .padding(.vertical, 4)
            ForEach(items) { item in
                GlassDivider()
                Button {
                    navigator.open(item.pageID, kind: kind(of: item))
                } label: {
                    row(item)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func row(_ item: LibraryItem) -> some View {
        let status = GameActions(model: model, navigator: navigator).status(of: item)
        return columns(
            HStack(spacing: 10) {
                ItemPicture(item: item, kind: .cover, showsName: false).frame(width: 24, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                Text(item.name).font(Glass.bold).lineLimit(1)
            },
            HStack(spacing: 6) {
                StatusDot(kind: status.kind)
                Text(status.title).lineLimit(1)
            }
            .foregroundStyle(Glass.colour(of: status.kind)),
            Text(item.store?.title ?? "Added by hand").lineLimit(1), Text(graphics(of: item)).lineLimit(1)
        )
        .frame(height: 46)
        .contentShape(Rectangle())
    }

    private func kind(of item: LibraryItem) -> ProgramKind {
        if case .game(let entry) = item { entry.kind } else { .game }
    }

    private func graphics(of item: LibraryItem) -> String {
        if case .game(let entry) = item { model.graphicsName(for: entry) } else { "Set in the store" }
    }

    private func sortHeader(_ title: String, sort: LibraryQuery.Sort) -> some View {
        Button {
            navigator.query.sort = sort
        } label: {
            GlassColumnHeader(title: navigator.query.sort == sort ? "\(title) ↓" : title)
        }
        .buttonStyle(.plain)
    }

    private func columns(
        _ name: some View, _ status: some View, _ store: some View, _ graphics: some View, padding: CGFloat = 8
    ) -> some View {
        HStack(spacing: 0) {
            name.padding(.horizontal, padding).frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            status.padding(.horizontal, padding).frame(width: 150, alignment: .leading)
            store.padding(.horizontal, padding).frame(width: 110, alignment: .leading)
            graphics.padding(.horizontal, padding).frame(width: 150, alignment: .leading)
        }
        .font(Glass.body)
    }
}
