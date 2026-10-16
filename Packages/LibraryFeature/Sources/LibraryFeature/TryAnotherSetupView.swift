import CoreModels
import SwiftUI

struct TryAnotherSetupView: View {
    static let frozenNote = "This game seems frozen: it has hardly used the processor for a minute."
    static let crashedNote = "A different graphics setup might stop this crash."
    static let steamNote = "Steam restarts too, because Steam only picks up a new setup when it starts."

    @Environment(AppModel.self) private var model
    let entry: LibraryEntry

    var body: some View {
        if model.canTryAnotherSetup(entry.id) {
            VStack(alignment: .leading, spacing: 6) {
                Label(
                    model.frozenGames.contains(entry.id) ? Self.frozenNote : Self.crashedNote,
                    systemImage: "snowflake")
                if entry.steamAppID != nil {
                    Text(Self.steamNote).foregroundStyle(.secondary)
                }
                Button("Try Another Setup") { model.tryAnotherSetup(for: entry.id) }
            }
        }
    }
}
