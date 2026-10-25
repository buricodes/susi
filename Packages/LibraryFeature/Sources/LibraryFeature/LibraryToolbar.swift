import SwiftUI

struct LibraryToolbar: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        @Bindable var navigator = navigator
        HStack(spacing: 4) {
            Button {
                navigator.dialog = .addGame
            } label: {
                label("Add Game", icon: .add)
            }
            .buttonStyle(RetroButtonStyle(height: 30))
            .keyboardShortcut("n")
            steamButton
            if !model.hasRockstarLauncher {
                Button {
                    navigator.dialog = .setUp(.rockstar)
                } label: {
                    label("Set Up Rockstar Games Launcher", icon: .download)
                }
                .buttonStyle(RetroButtonStyle(height: 30))
            }
            if !model.hasEpicGamesLauncher {
                Button {
                    navigator.dialog = .setUp(.epic)
                } label: {
                    label("Set Up Epic Games Launcher", icon: .download)
                }
                .buttonStyle(RetroButtonStyle(height: 30))
            }
            Rectangle().fill(.clear).frame(width: 2, height: 26).bevel(.thin).padding(.horizontal, 6)
            RetroIconButton(icon: .grid, help: "Icons", isSelected: navigator.layout == .icons) {
                navigator.showLibrary(as: .icons)
            }
            RetroIconButton(icon: .list, help: "Details", isSelected: navigator.layout == .list) {
                navigator.showLibrary(as: .list)
            }
            Spacer()
            Text("Sort by").foregroundStyle(Retro.muted)
            RetroPicker(
                title: "Sort by", selection: $navigator.query.sort,
                options: LibraryQuery.Sort.allCases.map { .init(value: $0, label: $0.title) }
            )
            .frame(width: 110)
            searchField(text: $navigator.query.text)
        }
        .padding(.horizontal, 8)
        .frame(height: 42)
        .overlay(alignment: .bottom) { RetroDivider() }
    }

    @ViewBuilder
    private var steamButton: some View {
        if model.hasSteam {
            Button {
                Task { await model.findSteamGames() }
            } label: {
                label("Look for New Steam Games", icon: .steam)
            }
            .buttonStyle(RetroButtonStyle(height: 30))
        } else {
            Button {
                navigator.dialog = .setUp(.steam)
            } label: {
                label("Set Up Steam", icon: .steam)
            }
            .buttonStyle(RetroButtonStyle(height: 30))
        }
    }

    private func label(_ text: String, icon: PixelIcon) -> some View {
        HStack(spacing: 6) {
            PixelIconView(icon)
            Text(text)
        }
    }

    private func searchField(text: Binding<String>) -> some View {
        HStack(spacing: 4) {
            PixelIconView(.search)
            TextField("Search games…", text: text)
                .textFieldStyle(.plain)
                .onChange(of: text.wrappedValue) { navigator.openGame = nil }
        }
        .padding(.horizontal, 6)
        .frame(width: 200, height: 22)
        .bevelled(.sunken, fill: Retro.field)
        .padding(.leading, 8)
    }
}
