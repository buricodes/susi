import SwiftUI

struct D3DMetalNoteView: View {
    static let note =
        "This game uses D3DMetal. Switch off frame generation in the game's own graphics settings: with it on, "
        + "D3DMetal can freeze. Unreal Engine games are started with -dx12 unless you choose another option."

    @Environment(AppModel.self) private var model
    let entry: LibraryEntry

    var body: some View {
        if model.backendInUse(by: entry) == .d3dmetal {
            Label(Self.note, systemImage: "info.circle")
        }
    }
}
