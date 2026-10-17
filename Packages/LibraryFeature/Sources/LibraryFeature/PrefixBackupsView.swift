import CoreModels
import PrefixKit
import SwiftUI

struct PrefixBackupsView: View {
    @Environment(AppModel.self) private var model
    let game: GameID
    @State private var backups: [PrefixBackup] = []
    @State private var restore: PrefixManager.RestoreRequest?
    @State private var isConfirmingRepair = false

    var body: some View {
        Section {
            ForEach(backups) { backup in
                LabeledContent(backup.createdAt.formatted(date: .abbreviated, time: .shortened)) {
                    Button("Restore…") { Task { restore = await model.prepareRestore(of: backup, for: game) } }
                        .disabled(model.activity(of: game).isActive)
                }
            }
            Button("Back Up Now") { Task { await model.backUp(game) } }
                .disabled(model.activity(of: game).isActive)
            Button("Repair…") { isConfirmingRepair = true }
                .disabled(model.activity(of: game).isActive)
        } header: {
            Text("Windows Environment")
        } footer: {
            Text(
                "A backup keeps a copy of this game's Windows settings, such as graphics settings. "
                    + "It does not include the game's files or saves.")
        }
        .task(id: model.activity(of: game)) { backups = await model.backups(of: game) }
        .confirmationDialog("Repair this Windows environment?", isPresented: $isConfirmingRepair) {
            Button("Repair") { Task { await model.repairEnvironment(of: game) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                "Wine updates this game's Windows environment again and Susi sets up its private folders. "
                    + "Nothing is deleted. Try this if the game stopped starting after an update or a crash.")
        }
        .confirmationDialog(
            "Restore this backup?", isPresented: .constant(restore != nil), presenting: restore
        ) { request in
            Button("Restore") {
                restore = nil
                Task { await model.confirmRestore(request) }
            }
            Button("Cancel", role: .cancel) { restore = nil }
        } message: { request in
            Text(
                "Windows settings for this game go back to how they were on "
                    + "\(request.backup.createdAt.formatted(date: .abbreviated, time: .shortened)). "
                    + "Changes made since then are lost. The game's files and saves are not touched.")
        }
    }
}
