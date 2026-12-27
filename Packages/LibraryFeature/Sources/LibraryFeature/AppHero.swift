import CoreModels
import LaunchKit
import SwiftUI

struct AppHero: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry

    var body: some View {
        let actions = GameActions(model: model, navigator: navigator)
        let status = actions.status(of: .game(entry))
        ProgramHero {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    StatusDot(kind: status.kind == .ready ? .running : status.kind)
                    Text(status.kind == .ready ? "Ready to open" : status.title)
                }
                Text(entry.displayName).font(ProgramHeroSize.title).lineLimit(2).minimumScaleFactor(0.6)
                HStack(spacing: 18) {
                    MainActionButton(action: actions.mainAction(of: .game(entry))).keyboardShortcut("r")
                    if navigator.justAdded == entry.id {
                        Button("Add Another") { navigator.startAdding(entry.kind) }.buttonStyle(QuietButtonStyle())
                    }
                }
            }
        } picture: {
            ProgramPicture(program: entry.executable)
        } glow: {
            ProgramGlow(program: entry.executable)
        }
    }
}

struct AppFacts: View {
    @Environment(AppModel.self) private var model
    let entry: LibraryEntry
    @State private var installed: InstalledCopy?
    @State private var lastOpened: Date?

    var body: some View {
        StatStrip(stats: stats)
            .task(id: entry.id) { installed = await model.installedCopy(of: entry) }
            .task(id: model.activity(of: entry.id)) { lastOpened = await model.lastOpened(entry.id) }
    }

    private var stats: [Stat] {
        [
            Stat(
                title: "Last opened",
                value: lastOpened?.formatted(.dateTime.day().month(.abbreviated).year()) ?? "Not yet",
                detail: lastOpened == nil ? installed.map { "Installed \($0.installedAt.namedDay)" } : nil),
            installed?.bytes.map {
                Stat(
                    title: "On this Mac", value: $0.formatted(.byteCount(style: .file)),
                    detail: "Without your own files")
            },
            Stat(
                title: "Wine", value: model.runtimeName(for: entry),
                detail: entry.runtimeInstallation == nil ? "Your usual one" : "Chosen for this app"),
        ].compactMap { $0 }
    }
}
