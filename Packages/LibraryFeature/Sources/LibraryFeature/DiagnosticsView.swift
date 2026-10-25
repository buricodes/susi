import CoreModels
import DiagnosticsKit
import SwiftUI

struct DiagnosticsPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            RetroPanel(title: "Launched this session") {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(launched) { row($0) }
                        if launched.isEmpty {
                            Text("No launches yet. Logs appear here after you play a game.")
                                .padding(.horizontal, 8).padding(.vertical, 12).frame(
                                    maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .well()
                .padding(6)
            }
            .frame(width: 300)
            if let entry = selected, let launch = model.lastLaunches[entry.id] {
                LaunchDetail(entry: entry, launch: launch)
            } else {
                Spacer()
            }
        }
    }

    private var launched: [LibraryEntry] {
        model.entries.filter { model.lastLaunches[$0.id] != nil }
    }

    private var selected: LibraryEntry? {
        launched.first { $0.id == navigator.selectedLaunch } ?? launched.first
    }

    private func row(_ entry: LibraryEntry) -> some View {
        let isSelected = entry.id == selected?.id
        let activity = model.activity(of: entry.id)
        return Button {
            navigator.selectedLaunch = entry.id
        } label: {
            HStack(spacing: 8) {
                CoverArt(entry: entry, showsName: false).frame(width: 20, height: 30).bevel(.thin)
                VStack(alignment: .leading) {
                    Text(entry.displayName).font(Retro.bold).lineLimit(1)
                    HStack(spacing: 5) {
                        StatusDot(kind: activity.kind)
                        Text(activity.title).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .frame(height: 40)
            .foregroundStyle(isSelected ? .white : Retro.ink)
            .background(isSelected ? Retro.teal : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct LaunchDetail: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry
    let launch: AppModel.LaunchSummary
    @State private var output = ""
    @State private var errors = ""

    var body: some View {
        let activity = model.activity(of: entry.id)
        let actions = GameActions(model: model, navigator: navigator)
        RetroPanel(title: entry.displayName) {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        fact("Result") {
                            HStack(spacing: 5) {
                                StatusDot(kind: activity.kind, size: 8)
                                Text(activity.title)
                            }
                        }
                        fact("Problem type") { Text(launch.problemCategory?.title ?? "No problem found") }
                    }
                    ForEach(launch.findings, id: \.self) { finding in
                        RetroNotice(tone: .warning) {
                            Text(finding.summary)
                            if let suggestion = finding.suggestion {
                                Text("Suggestion: \(suggestion)").foregroundStyle(Retro.muted)
                            }
                        }
                    }
                    log("Game output (last \(LogTail.defaultLineCount) lines)", text: output, isConsole: false)
                    log(
                        "Wine errors and messages (last \(LogTail.defaultLineCount) lines)", text: errors,
                        isConsole: true)
                    HStack(spacing: 6) {
                        Button("Show Logs") { actions.showLogs(entry.id) }
                        Button("Export Diagnostics…") { Task { await actions.exportDiagnostics(of: entry) } }
                    }
                    .buttonStyle(.retro)
                }
                .padding(8)
            }
        }
        .task(id: launch) {
            output = await LogTail.lastLines(of: LaunchLogDirectory(url: launch.logs).standardOutput)
            errors = await LogTail.lastLines(of: LaunchLogDirectory(url: launch.logs).standardError)
        }
    }

    private func fact(_ title: String, @ViewBuilder value: () -> some View) -> some View {
        VStack(alignment: .leading) {
            Text(title).font(Retro.small).foregroundStyle(Retro.muted)
            value().font(Retro.bold)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .bevelled(.sunken, fill: Retro.field)
    }

    private func log(_ title: String, text: String, isConsole: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(Retro.bold)
            Text(text.isEmpty ? "Empty" : text)
                .font(Retro.mono)
                .lineSpacing(4)
                .foregroundStyle(isConsole ? Retro.consoleText : Retro.ink)
                .textSelection(.enabled)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .bevelled(.sunken, fill: isConsole ? Retro.consoleBackground : Retro.field)
        }
    }
}
