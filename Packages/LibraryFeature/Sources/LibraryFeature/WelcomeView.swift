import SwiftUI
import UniformTypeIdentifiers

struct WelcomeView: View {
    static let toolkitPage = URL(string: "https://developer.apple.com/games/game-porting-toolkit/")
    static let introduction =
        "Susi runs Windows games on this Mac with Wine. Three steps get you started; only the first is needed, "
        + "and you can come back here from Help."

    @Environment(AppModel.self) private var model
    @State private var isChoosingToolkit = false
    @State private var isSettingUpSteam = false

    var body: some View {
        Form {
            Section { Text(Self.introduction) }
            if model.needsRuntime {
                GetRuntimeSection()
            } else {
                Section("1. Wine") { Label("Wine is ready.", systemImage: "checkmark.circle.fill") }
            }
            Section("2. DirectX 12 (optional)") {
                if model.hasD3DMetal {
                    Label("Apple's D3DMetal is imported.", systemImage: "checkmark.circle.fill")
                } else {
                    Text(SettingsView.d3dmetalExplanation).foregroundStyle(.secondary)
                    HStack {
                        if let page = Self.toolkitPage {
                            Link("Open Apple's Download Page", destination: page)
                        }
                        Spacer()
                        Button("Import from Game Porting Toolkit…") { isChoosingToolkit = true }
                            .disabled(model.isImportingD3DMetal)
                    }
                }
            }
            Section("3. Steam (optional)") {
                if model.hasSteam {
                    Label("Steam is set up.", systemImage: "checkmark.circle.fill")
                } else {
                    Button("Set Up Steam…") { isSettingUpSteam = true }
                }
            }
            HStack {
                Spacer()
                Button(model.needsRuntime ? "Later" : "Start Playing") { model.finishWelcome() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 560, minHeight: 520)
        .fileImporter(isPresented: $isChoosingToolkit, allowedContentTypes: [.diskImage]) { result in
            if case .success(let url) = result {
                Task { await model.importD3DMetal(from: url) }
            }
        }
        .sheet(isPresented: $isSettingUpSteam) {
            ClientSetupView(client: .steam) {}
        }
    }
}
