import CoreModels
import LaunchKit
import SwiftUI

struct LibraryView: View {
    @Environment(AppModel.self) private var model
    @Binding var selection: GameID?
    @State private var isAddingGame = false
    @State private var isSettingUpSteam = false

    var body: some View {
        List(model.entries, selection: $selection) { entry in
            HStack {
                VStack(alignment: .leading) {
                    Text(entry.displayName).font(.headline)
                    StatusLabel(activity: model.activity(of: entry.id)).font(.caption)
                }
                Spacer()
                PlayStopButton(game: entry.id)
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
            if !model.hasSteam {
                Button("Set Up Steam", systemImage: "arrow.down.app") { isSettingUpSteam = true }
            }
            Button("Add Game", systemImage: "plus") { isAddingGame = true }
                .keyboardShortcut("n")
        }
        .sheet(isPresented: $isAddingGame) {
            AddGameView { entry in selection = entry.id }
        }
        .sheet(isPresented: $isSettingUpSteam) {
            SteamSetupView { selection = SteamClient.gameID }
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
        case .preparing, .settingUpEnvironment, .updatingEnvironment, .installingComponent, .stopping, .backingUp,
            .restoring:
            ProgressView().controlSize(.small).accessibilityLabel("Working")
        default:
            Button("Play", systemImage: "play.fill") { model.play(game) }
        }
    }
}
