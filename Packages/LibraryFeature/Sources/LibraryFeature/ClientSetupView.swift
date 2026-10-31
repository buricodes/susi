import LaunchKit
import SwiftUI

struct ClientSetupView: View {
    enum Client: String, Identifiable {
        case steam
        case rockstar
        case epic

        var id: Self { self }

        var setup: ClientSetup {
            switch self {
            case .steam: SteamClient.setup
            case .rockstar: RockstarLauncher.setup
            case .epic: EpicGamesLauncher.setup
            }
        }

        var explanation: String {
            switch self {
            case .steam:
                "Susi downloads Valve's official Windows Steam installer and installs Steam in its own Windows "
                    + "environment. You sign in later in Steam's own window. Susi never sees, stores or fills in your "
                    + "Steam login."
            case .rockstar:
                "Susi downloads Rockstar's official Windows installer and installs the Rockstar Games Launcher in its "
                    + "own Windows environment. You sign in later in the launcher's own window. Susi never sees, "
                    + "stores or fills in your Rockstar login. Games bought on Steam install their own launcher "
                    + "inside Steam instead."
            case .epic:
                "Susi downloads Epic's official Windows installer and installs the Epic Games Launcher in its own "
                    + "Windows environment. You sign in later in the launcher's own window. Susi never sees, stores "
                    + "or fills in your Epic login. Games that use anti cheat, such as Fortnite, do not work."
            }
        }
    }

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let client: Client
    let onFinish: () -> Void

    private var isSetUp: Bool {
        model.entries.contains { $0.id == client.setup.gameID }
    }

    var body: some View {
        Group {
            if let progress = model.installProgress {
                InstallProgressView(progress: progress)
            } else {
                Form {
                    Section("Set Up \(client.setup.displayName)") {
                        Text(client.explanation)
                        HStack {
                            Button("Cancel") { dismiss() }
                            Spacer()
                            Button("Set Up \(client.setup.displayName)") { start() }
                                .keyboardShortcut(.defaultAction)
                        }
                    }
                }
                .formStyle(.grouped)
            }
        }
        .frame(minWidth: 460, minHeight: 220)
        .interactiveDismissDisabled(model.installProgress != nil)
        .onChange(of: isSetUp) { _, isSetUp in
            if isSetUp {
                onFinish()
                dismiss()
            }
        }
    }

    private func start() {
        switch client {
        case .steam: model.setUpSteam()
        case .rockstar: model.setUpRockstarLauncher()
        case .epic: model.setUpEpicGamesLauncher()
        }
    }
}
