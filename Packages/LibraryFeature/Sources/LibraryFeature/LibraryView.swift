import CoreModels
import LaunchKit
import SwiftUI

struct LibraryView: View {
    @Environment(AppModel.self) private var model
    @Binding var selection: GameID?
    let showRuntimes: () -> Void
    @State private var isAddingGame = false
    @State private var settingUp: ClientSetupView.Client?

    var body: some View {
        List(model.entries, selection: $selection) { entry in
            HStack {
                GameIconView(program: entry.executable)
                VStack(alignment: .leading) {
                    Text(entry.displayName).font(.headline)
                    HStack {
                        StatusLabel(activity: model.activity(of: entry.id))
                        if entry.steamAppID != nil {
                            Text("Steam").foregroundStyle(.secondary)
                        }
                    }
                    .font(.caption)
                }
                Spacer()
                PlayStopButton(game: entry.id)
            }
        }
        .safeAreaInset(edge: .top) {
            if model.needsRuntime {
                HStack {
                    Label("Susi needs a Wine runtime to run games.", systemImage: "shippingbox")
                    Spacer()
                    Button("Get Wine…", action: showRuntimes)
                }
                .padding()
                .background(.bar)
            }
        }
        .overlay {
            if model.entries.isEmpty {
                ContentUnavailableView(
                    "No games yet", systemImage: "gamecontroller",
                    description: Text("Add a Windows game you already have installed."))
            }
        }
        .navigationTitle("Library")
        .toolbar {
            if model.hasSteam {
                Button("Find Steam Games", systemImage: "arrow.clockwise") { Task { await model.findSteamGames() } }
            } else {
                Button("Set Up Steam", systemImage: "arrow.down.app") { settingUp = .steam }
            }
            if !model.hasRockstarLauncher {
                Button("Set Up Rockstar Games Launcher", systemImage: "star.square") { settingUp = .rockstar }
            }
            if !model.hasEpicGamesLauncher {
                Button("Set Up Epic Games Launcher", systemImage: "e.square") { settingUp = .epic }
            }
            Button("Add Game", systemImage: "plus") { isAddingGame = true }
                .keyboardShortcut("n")
        }
        .sheet(isPresented: $isAddingGame) {
            AddGameView { entry in selection = entry.id }
        }
        .sheet(item: $settingUp) { client in
            ClientSetupView(client: client) { selection = client.setup.gameID }
        }
    }
}

struct PlayStopButton: View {
    @Environment(AppModel.self) private var model
    let game: GameID

    var body: some View {
        switch model.activity(of: game) {
        case .running:
            Button("Stop", systemImage: "stop.fill") { model.stop(game) }
        case .preparing, .startingInSteam, .settingUpEnvironment, .updatingEnvironment, .installingComponent, .stopping,
            .backingUp, .restoring:
            ProgressView().controlSize(.small).accessibilityLabel("Working")
        default:
            Button("Play", systemImage: "play.fill") { model.play(game) }
        }
    }
}
