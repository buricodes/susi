import SwiftUI
import UniformTypeIdentifiers

struct WelcomeDialog: View {
    static let introduction =
        "Susi runs Windows games on this Mac with Wine. There are three steps; only the first is needed."

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var isChoosingToolkit = false

    var body: some View {
        RetroDialog(
            title: "Welcome to Susi", width: 620,
            buttons: model.needsRuntime
                ? [RetroDialogButton(label: "Later") { model.finishWelcome() }]
                : [RetroDialogButton(label: "Start Playing", isPrimary: true) { model.finishWelcome() }],
            isClosable: true
        ) {
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Susi").font(Retro.heading(28))
                    Text("Windows games on this Mac, with Wine.").font(Retro.small).opacity(0.85)
                    Spacer()
                }
                .foregroundStyle(Retro.headerText)
                .padding(EdgeInsets(top: 16, leading: 12, bottom: 16, trailing: 12))
                .frame(width: 150)
                .frame(maxHeight: .infinity)
                .background(Retro.headerTeal)
                VStack(alignment: .leading, spacing: 12) {
                    Text(Self.introduction).fixedSize(horizontal: false, vertical: true)
                    wineStep
                    toolkitStep
                    steamStep
                }
                .padding(16)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .fileImporter(isPresented: $isChoosingToolkit, allowedContentTypes: [.diskImage]) { result in
            if case .success(let url) = result {
                Task { await model.importD3DMetal(from: url) }
            }
        }
    }

    private var wineStep: some View {
        let offered = model.runtimeReleases.map { "\($0.name) (\($0.bytes.formatted(.byteCount(style: .file))))" }
        return step(
            "1. Wine", isDone: !model.needsRuntime,
            text: model.needsRuntime
                ? (offered.isEmpty
                    ? "Susi needs Wine to run games." : "Susi offers \(offered.joined(separator: ", ")).")
                : "Ready: \(model.defaultRuntimeName ?? "Wine").",
            action: model.needsRuntime ? "Get Wine…" : nil
        ) {
            model.finishWelcome()
            navigator.show(.runtimes)
        }
    }

    private var toolkitStep: some View {
        VStack(alignment: .leading, spacing: 6) {
            step(
                "2. DirectX 12 (optional)", isDone: model.hasD3DMetal,
                text: model.hasD3DMetal
                    ? "D3DMetal is imported."
                    : "D3DMetal comes from Apple’s Game Porting Toolkit. "
                        + "Download it with your Apple ID, then import it.",
                action: model.hasD3DMetal || model.isImportingD3DMetal ? nil : "Import…"
            ) { isChoosingToolkit = true }
            if !model.hasD3DMetal, let page = PreferencesPage.toolkitPage {
                Link("Apple’s Game Porting Toolkit download page", destination: page).foregroundStyle(Retro.teal)
                    .padding(.leading, 36)
            }
        }
    }

    private var steamStep: some View {
        step(
            "3. Steam (optional)", isDone: model.hasSteam,
            text: model.hasSteam ? "Steam is set up." : "Play the Windows games you own on Steam.",
            action: model.hasSteam ? nil : "Set Up…"
        ) { navigator.dialog = .setUp(.steam) }
    }

    private func step(
        _ title: String, isDone: Bool, text: String, action: String?, perform: @escaping () -> Void
    ) -> some View {
        RetroGroup(title: title) {
            HStack(spacing: 8) {
                PixelIconView(isDone ? .done : .pending)
                Text(text).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if let action {
                    Button(action, action: perform).buttonStyle(RetroButtonStyle(height: 22))
                }
            }
        }
    }
}
