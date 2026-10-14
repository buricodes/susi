import LaunchKit
import SwiftUI

struct SteamSetupView: View {
    static let explanation =
        "Susi downloads Valve's official Windows Steam installer and installs Steam in its own Windows environment. "
        + "You sign in later in Steam's own window. Susi never sees, stores or fills in your Steam login."

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let onFinish: () -> Void

    var body: some View {
        Group {
            if let progress = model.installProgress {
                InstallProgressView(progress: progress)
            } else {
                Form {
                    Section("Set Up Steam") {
                        Text(Self.explanation)
                        HStack {
                            Button("Cancel") { dismiss() }
                            Spacer()
                            Button("Set Up Steam") { model.setUpSteam() }
                                .keyboardShortcut(.defaultAction)
                        }
                    }
                }
                .formStyle(.grouped)
            }
        }
        .frame(minWidth: 460, minHeight: 220)
        .interactiveDismissDisabled(model.installProgress != nil)
        .onChange(of: model.hasSteam) { _, isSetUp in
            if isSetUp {
                onFinish()
                dismiss()
            }
        }
    }
}
