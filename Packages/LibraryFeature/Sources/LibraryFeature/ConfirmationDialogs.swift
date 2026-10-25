import CoreModels
import PrefixKit
import SwiftUI

struct RemoveDialog: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let removal: AppModel.PendingRemoval
    @State private var deletesEnvironment = false

    var body: some View {
        RetroDialog(
            title: "Remove “\(removal.entry.displayName)”",
            buttons: [
                RetroDialogButton(label: "Cancel") { navigator.dialog = nil },
                RetroDialogButton(label: "Remove", isPrimary: true, role: .destructive) { confirm() },
            ],
            isClosable: true
        ) {
            HStack(alignment: .top, spacing: 12) {
                PixelIconView(.largeWarning)
                VStack(alignment: .leading, spacing: 8) {
                    RetroChoice(label: "Remove from the library only", isSelected: !deletesEnvironment) {
                        deletesEnvironment = false
                    }
                    if removal.prefixDeletion != nil {
                        RetroChoice(label: "Also delete its Windows environment", isSelected: deletesEnvironment) {
                            deletesEnvironment = true
                        }
                    }
                    Text(message).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 8).padding(
                        .vertical, 6
                    )
                    .frame(maxWidth: .infinity, alignment: .leading).bevelled(.thin, fill: Retro.field)
                }
            }
            .padding(EdgeInsets(top: 16, leading: 12, bottom: 12, trailing: 12))
        }
    }

    private var message: String {
        guard deletesEnvironment, let deletion = removal.prefixDeletion else {
            return "The game’s files are not touched."
        }
        return "This deletes \(deletion.folder.path) and everything in it, including games installed there, their "
            + "saves and the environment’s backups. This cannot be undone."
    }

    private func confirm() {
        navigator.dialog = nil
        navigator.openGame = nil
        Task { await model.confirmRemoval(removal, deletingPrefix: deletesEnvironment) }
    }
}

struct RestoreDialog: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let request: PrefixManager.RestoreRequest

    var body: some View {
        let date = request.backup.createdAt.formatted(date: .abbreviated, time: .shortened)
        RetroDialog(
            title: "Restore Backup", width: 460,
            buttons: [
                RetroDialogButton(label: "Cancel") { navigator.dialog = nil },
                RetroDialogButton(label: "Restore", isPrimary: true) {
                    navigator.dialog = nil
                    Task { await model.confirmRestore(request) }
                },
            ],
            isClosable: true
        ) {
            DialogMessage(
                icon: .largeWarning, headline: "Restore the backup from \(date)?",
                text: "Changes to the game’s Windows settings made after this backup are lost. "
                    + "The game’s files and saves are not touched.")
        }
    }
}

struct RepairDialog: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let game: GameID

    var body: some View {
        RetroDialog(
            title: "Repair", width: 440,
            buttons: [
                RetroDialogButton(label: "Cancel") { navigator.dialog = nil },
                RetroDialogButton(label: "Repair", isPrimary: true) {
                    navigator.dialog = nil
                    Task { await model.repairEnvironment(of: game) }
                },
            ],
            isClosable: true
        ) {
            DialogMessage(
                icon: .information, headline: "Repair the Windows environment?",
                text: "Wine updates this game’s Windows environment again and Susi sets up its private folders. "
                    + "Nothing is deleted. Try this if the game stopped starting after an update or a crash.")
        }
    }
}
