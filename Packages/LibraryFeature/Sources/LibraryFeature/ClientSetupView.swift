import LaunchKit
import SwiftUI

struct ClientSetupDialog: View {
    enum Client: Equatable {
        case steam
        case rockstar
        case epic

        var setup: ClientSetup {
            switch self {
            case .steam: SteamClient.setup
            case .rockstar: RockstarLauncher.setup
            case .epic: EpicGamesLauncher.setup
            }
        }
    }

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let client: Client

    var body: some View {
        let name = client.setup.displayName
        RetroDialog(
            title: "Set Up \(name)",
            buttons: [
                RetroDialogButton(label: "Cancel") { navigator.dialog = nil },
                RetroDialogButton(label: "Set Up", isPrimary: true) { start() },
            ],
            isClosable: true
        ) {
            HStack(alignment: .top, spacing: 12) {
                PixelIconView(.setup)
                VStack(alignment: .leading, spacing: 8) {
                    Text(
                        "Susi downloads the official Windows installer for \(name) and installs it in its own "
                            + "Windows environment."
                    )
                    .fixedSize(horizontal: false, vertical: true)
                    RetroNotice(tone: .note, icon: .lock) {
                        Text("You sign in in \(name)’s own window. Susi never sees, stores or fills in your login.")
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if client == .epic {
                        Text("Games that use anti cheat, such as Fortnite, do not work.").foregroundStyle(Retro.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if client == .rockstar {
                        Text("Games bought on Steam install their own launcher inside Steam instead.").foregroundStyle(
                            Retro.muted
                        )
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(EdgeInsets(top: 16, leading: 12, bottom: 12, trailing: 12))
        }
    }

    private func start() {
        navigator.dialog = nil
        switch client {
        case .steam: model.setUpSteam()
        case .rockstar: model.setUpRockstarLauncher()
        case .epic: model.setUpEpicGamesLauncher()
        }
    }
}
