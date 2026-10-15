import CoreModels
import SwiftUI

struct GraphicsSettingsView: View {
    static let baseChoices: [GraphicsBackend] = [.dxmt, .wined3d]
    static let explanation =
        "DXMT draws Direct3D 10 and 11 with Metal. Some programs, such as some game launchers, need Wine's own."
    static let unknownProgramWarning =
        "No program with this name is in the game's folder. The name must match the program's file name exactly."
    static let typingPause = Duration.milliseconds(400)

    @Environment(AppModel.self) private var model
    let entry: LibraryEntry
    @State private var newProgram = ""
    @State private var newBackend = GraphicsBackend.wined3d
    @State private var isUnknownProgram = false

    var body: some View {
        Section {
            Picker("Default", selection: defaultBackend) {
                ForEach(choices, id: \.self) { Text(Self.name(of: $0)).tag($0) }
            }
            ForEach(programs, id: \.self) { program in
                LabeledContent(program) {
                    HStack {
                        Text(Self.name(of: entry.programBackends?[program] ?? entry.effectiveGraphicsBackend))
                        Button("Remove", systemImage: "minus.circle") { save(removing: program) }
                            .labelStyle(.iconOnly)
                    }
                }
            }
            HStack {
                TextField("Program", text: $newProgram, prompt: Text("for example launcher.exe"))
                Picker("Backend", selection: $newBackend) {
                    ForEach(choices, id: \.self) { Text(Self.name(of: $0)).tag($0) }
                }
                .labelsHidden()
                Button("Add") { save(adding: typedProgram) }
                    .disabled(typedProgram.isEmpty)
            }
            if isUnknownProgram {
                Label(Self.unknownProgramWarning, systemImage: "exclamationmark.triangle")
            }
        } header: {
            Text("Graphics")
        } footer: {
            Text(Self.explanation)
        }
        .task(id: typedProgram) {
            isUnknownProgram = false
            guard !typedProgram.isEmpty, (try? await Task.sleep(for: Self.typingPause)) != nil else {
                return
            }
            isUnknownProgram = await !model.hasProgram(named: typedProgram, in: entry)
        }
    }

    private var typedProgram: String {
        newProgram.trimmingCharacters(in: .whitespaces)
    }

    static func name(of backend: GraphicsBackend) -> String {
        switch backend {
        case .dxmt: "DXMT (Metal)"
        case .wined3d: "Wine's own (wined3d)"
        case .d3dmetal: "D3DMetal (DirectX 12)"
        case .dxvk: "DXVK"
        }
    }

    private var choices: [GraphicsBackend] {
        model.hasD3DMetal ? Self.baseChoices + [.d3dmetal] : Self.baseChoices
    }

    private var programs: [String] {
        (entry.programBackends ?? [:]).keys.sorted()
    }

    private var defaultBackend: Binding<GraphicsBackend> {
        Binding(
            get: { entry.effectiveGraphicsBackend },
            set: { model.updateGraphics(of: entry.id, backend: $0, programBackends: entry.programBackends ?? [:]) })
    }

    private func save(adding program: String) {
        var overrides = entry.programBackends ?? [:]
        overrides[program] = newBackend
        model.updateGraphics(of: entry.id, backend: entry.effectiveGraphicsBackend, programBackends: overrides)
        newProgram = ""
    }

    private func save(removing program: String) {
        var overrides = entry.programBackends ?? [:]
        overrides[program] = nil
        model.updateGraphics(of: entry.id, backend: entry.effectiveGraphicsBackend, programBackends: overrides)
    }
}
