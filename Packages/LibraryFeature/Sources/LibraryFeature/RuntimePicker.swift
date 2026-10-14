import CoreModels
import RuntimeKit
import SwiftUI

struct RuntimePicker: View {
    @Environment(AppModel.self) private var model
    let entry: LibraryEntry

    var body: some View {
        Picker("Runtime", selection: choice) {
            Text(defaultLabel).tag(URL?.none)
            ForEach(model.runtimeStatuses, id: \.installation) { status in
                Text(label(for: status)).tag(URL?.some(status.installation))
            }
        }
    }

    private var choice: Binding<URL?> {
        Binding(get: { entry.runtimeInstallation }, set: { model.updateRuntime(of: entry.id, to: $0) })
    }

    private var defaultLabel: String {
        guard let preferred = model.settings.preferredRuntime else {
            return "Default"
        }
        return "Default (\(RuntimeNaming.displayName(for: preferred)))"
    }

    private func label(for status: RuntimeManager.Status) -> String {
        let name = RuntimeNaming.displayName(for: status.installation)
        switch status.health {
        case .healthy(let info): return "\(name), Wine \(info.version)"
        case .unhealthy: return "\(name), not working"
        }
    }
}
