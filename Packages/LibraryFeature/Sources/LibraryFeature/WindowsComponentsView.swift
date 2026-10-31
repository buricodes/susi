import CoreModels
import SwiftUI

struct WindowsComponentsView: View {
    @Environment(AppModel.self) private var model
    let entry: LibraryEntry

    var body: some View {
        Section {
            ForEach(WindowsComponentID.allCases, id: \.self) { component in
                Toggle(component.displayName, isOn: binding(for: component))
            }
        } header: {
            Text("Windows Components")
        } footer: {
            Text(
                "Turned on components are downloaded from Microsoft or WineHQ, checked and installed the next time you "
                    + "play. Only turn one on if the game asks for it.")
        }
    }

    private func binding(for component: WindowsComponentID) -> Binding<Bool> {
        Binding(
            get: { entry.components?.contains(component) == true },
            set: { isOn in
                let others = (entry.components ?? []).filter { $0 != component }
                model.updateComponents(of: entry.id, to: isOn ? others + [component] : others)
            })
    }
}
