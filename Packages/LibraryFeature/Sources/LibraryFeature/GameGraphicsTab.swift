import CoreModels
import SwiftUI

struct GameGraphicsTab: View {
    static let baseChoices: [GraphicsBackend] = [.dxmt, .wined3d]
    static let explanation =
        "DXMT draws Direct3D 10 and 11 with Metal. Some programs, such as some game launchers, need Wine’s own."
    static let typingPause = Duration.milliseconds(400)

    @Environment(AppModel.self) private var model
    let entry: LibraryEntry
    @State private var newProgram = ""
    @State private var newBackend = GraphicsBackend.wined3d
    @State private var isUnknownProgram = false

    var body: some View {
        let isBusy = model.activity(of: entry.id).kind == .busy
        HStack(alignment: .top, spacing: 12) {
            GlassGroup(title: "Default graphics") {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(choices, id: \.self) { backend in
                        GlassChoice(label: backend.displayName, isSelected: entry.effectiveGraphicsBackend == backend) {
                            save(default: backend)
                        }
                    }
                }
                .disabled(isBusy)
                GlassHint(text: Self.explanation)
                if !model.hasD3DMetal {
                    Text("D3DMetal (DirectX 12) appears here once it is imported in Preferences.").foregroundStyle(
                        Glass.muted)
                }
            }
            .frame(width: 320)
            GlassGroup(title: "Programs with their own graphics choice") {
                overridesTable
                addRow
                if isUnknownProgram {
                    GlassNotice(tone: .warning) {
                        Text("No program called \(typedProgram) is in this game’s folder. The name must match exactly.")
                    }
                }
            }
        }
        .task(id: typedProgram) {
            isUnknownProgram = false
            guard !typedProgram.isEmpty, (try? await Task.sleep(for: Self.typingPause)) != nil else {
                return
            }
            isUnknownProgram = await !model.hasProgram(named: typedProgram, in: entry)
        }
    }

    private var overridesTable: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                GlassColumnHeader(title: "Program")
                GlassColumnHeader(title: "Graphics").frame(width: 200)
                GlassColumnHeader(title: "").frame(width: 80)
            }
            ForEach(programs, id: \.self) { program in
                HStack(spacing: 0) {
                    Text(program).font(Glass.mono).padding(.horizontal, 6).frame(
                        maxWidth: .infinity, alignment: .leading)
                    Text((entry.programBackends?[program] ?? entry.effectiveGraphicsBackend).displayName)
                        .padding(.horizontal, 6).frame(width: 200, alignment: .leading)
                    Button("Remove") { save(removing: program) }.buttonStyle(GlassButtonStyle(height: 20))
                        .padding(.horizontal, 4).frame(width: 80, alignment: .leading)
                }
                .frame(height: 28)
            }
            if programs.isEmpty {
                Text("Every program uses the default.").foregroundStyle(Glass.muted).padding(.horizontal, 6)
                    .padding(.vertical, 8).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .well()
    }

    private var addRow: some View {
        HStack(spacing: 6) {
            TextField("Program", text: $newProgram, prompt: Text("Program name, for example launcher.exe"))
                .glassField(monospaced: true)
            GlassPicker(
                title: "Graphics for this program", selection: $newBackend,
                options: choices.map { .init(value: $0, label: $0.displayName) }
            )
            .frame(width: 200)
            Button("Add") { save(adding: typedProgram) }.buttonStyle(GlassButtonStyle(height: 22))
                .disabled(typedProgram.isEmpty)
        }
    }

    private var typedProgram: String {
        newProgram.trimmingCharacters(in: .whitespaces)
    }

    private var choices: [GraphicsBackend] {
        model.hasD3DMetal ? Self.baseChoices + [.d3dmetal] : Self.baseChoices
    }

    private var programs: [String] {
        (entry.programBackends ?? [:]).keys.sorted()
    }

    private func save(default backend: GraphicsBackend) {
        model.updateGraphics(of: entry.id, backend: backend, programBackends: entry.programBackends ?? [:])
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
