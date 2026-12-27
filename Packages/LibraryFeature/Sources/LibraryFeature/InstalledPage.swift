import CoreModels
import SwiftUI

struct InstalledPage: View {
    static let heroHeight: CGFloat = 560

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var selectedID: String?

    var body: some View {
        let items = LibraryQuery().apply(to: LibraryItem.installed(model.entries, epic: model.epicGames)) {
            model.activity(of: $0).kind
        }
        if let current = Showcase.selected(selectedID, in: items) {
            ItemPage(item: current, heroHeight: Self.heroHeight) {
                InstalledStrip(items: items, selectedID: current.id) { selectedID = $0 }
            }
        } else {
            ShelfPage(
                title: "Installed", subtitle: "Games on this Mac, ready to play.", items: items,
                empty: LibraryMessage(
                    title: "Nothing installed yet",
                    text: "Install a game from your library and it appears here.", action: "Go to Library"
                ) { navigator.show(.library) }
            ) { EmptyView() }
        }
    }
}

private struct InstalledStrip: View {
    static let tileSize: CGFloat = 60
    static let selectedSize: CGFloat = 78
    static let widest: CGFloat = 420

    let items: [LibraryItem]
    let selectedID: String
    let select: (String) -> Void

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(items) { item in
                        tile(item).id(item.id)
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled(items.count <= 5)
            .onChange(of: selectedID) { _, id in
                withAnimation(Glass.motion) { reader.scrollTo(id, anchor: .center) }
            }
        }
        .frame(maxWidth: Self.widest, alignment: .leading)
        .scrollWheelSteps { step in
            if let next = Showcase.neighbour(of: selectedID, in: items, step: step) {
                select(next.id)
            }
        }
    }

    private func tile(_ item: LibraryItem) -> some View {
        let isSelected = item.id == selectedID
        let size = isSelected ? Self.selectedSize : Self.tileSize
        let shape = RoundedRectangle(cornerRadius: isSelected ? 18 : 14, style: .continuous)
        return Button {
            select(item.id)
        } label: {
            ItemPicture(item: item, kind: .cover)
                .frame(width: size, height: size)
                .clipShape(shape)
                .shadow(color: .black.opacity(0.4), radius: isSelected ? 14 : 8, y: 5)
                .opacity(isSelected ? 1 : 0.8)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .animation(Glass.motion, value: isSelected)
        .help(item.name)
        .accessibilityLabel(item.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
