import CoreModels
import LaunchKit
import SwiftUI

struct ItemPage<Top: View>: View {
    let item: LibraryItem
    var heroHeight = GamePageHeroSize.height
    @ViewBuilder let top: Top

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if let launcher {
                    StoreBanner(entry: launcher.entry, store: launcher.store)
                        .padding([.top, .horizontal], Glass.pageInsets.leading)
                } else if let app {
                    AppHero(entry: app)
                } else {
                    GamePageHero(item: item, height: heroHeight) { top }
                }
                details.id(item.id).padding(Glass.pageInsets)
            }
        }
        .scrollIndicators(.hidden)
    }

    private var launcher: (entry: LibraryEntry, store: LibraryStore)? {
        guard case .game(let entry) = item, let store = LibraryStore.allCases.first(where: { $0.launcher == entry.id })
        else {
            return nil
        }
        return (entry, store)
    }

    private var app: LibraryEntry? {
        if case .game(let entry) = item, entry.kind == .app { entry } else { nil }
    }

    @ViewBuilder
    private var details: some View {
        if case .game(let entry) = item {
            GameDetails(entry: entry)
        } else if let store = item.store {
            StoreItemDetails(item: item, store: store)
        }
    }
}

private struct GameDetails: View {
    @Environment(AppModel.self) private var model
    let entry: LibraryEntry
    @State private var showsSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            if let trouble = model.trouble(of: entry.id) {
                TroubleDetails(entry: entry, trouble: trouble)
                GlassRow(title: "Game settings", detail: "Launch options, graphics and files") {
                    Button(showsSettings ? "Hide" : "Show") { showsSettings.toggle() }.buttonStyle(QuietButtonStyle())
                }
                if showsSettings {
                    settings
                }
            } else {
                facts
                settings
            }
        }
    }

    @ViewBuilder
    private var facts: some View {
        if entry.kind == .app {
            AppFacts(entry: entry)
        } else {
            GameStoreDetails(entry: entry)
        }
    }

    private var settings: some View {
        MasonryLayout {
            GameGeneralTab(entry: entry)
            if entry.id != SteamClient.gameID, entry.kind == .game {
                GameWorkedTab(entry: entry)
            }
            GameFilesTab(entry: entry)
            if entry.steamAppID == nil {
                GameGraphicsTab(entry: entry)
                GameWindowsTab(entry: entry)
            }
        }
    }
}
