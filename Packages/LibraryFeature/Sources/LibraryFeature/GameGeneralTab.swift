import CoreModels
import SwiftUI

struct GameGeneralTab: View {
    let entry: LibraryEntry

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            GameStatusGroup(entry: entry)
            GameInformationGroup(entry: entry)
        }
    }
}

private struct GameStatusGroup: View {
    static let frozenNote = "This game seems frozen: it has hardly used the processor for a minute."
    static let crashedNote = "A different graphics setup might stop this crash."
    static let steamNote = "Steam restarts too, because Steam only picks up a new setup when it starts."

    @Environment(AppModel.self) private var model
    let entry: LibraryEntry

    var body: some View {
        let activity = model.activity(of: entry.id)
        RetroGroup(title: "Status") {
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
                GridRow {
                    Text("Now").foregroundStyle(Retro.muted).frame(width: 88, alignment: .leading)
                    HStack(spacing: 6) {
                        StatusDot(kind: activity.kind, size: 8)
                        Text(activity.title).font(Retro.bold)
                    }
                }
                if let explanation = activity.explanation {
                    GridRow(alignment: .top) {
                        Text("Last launch").foregroundStyle(Retro.muted)
                        Text(explanation).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            if case .failed(let message, let suggestions) = activity {
                RetroNotice(tone: .error) {
                    Text(message).font(Retro.bold)
                    if !suggestions.isEmpty {
                        Text("Suggestions").foregroundStyle(Retro.muted)
                    }
                    ForEach(suggestions, id: \.self) { Text("• \($0)") }
                }
            }
            findings
            if model.canTryAnotherSetup(entry.id) {
                tryAnother(isBusy: activity.kind == .busy)
            }
        }
    }

    @ViewBuilder
    private var findings: some View {
        let findings = model.lastLaunches[entry.id]?.findings ?? []
        if !findings.isEmpty {
            Text("Possible problems in the last log").foregroundStyle(Retro.muted)
            ForEach(findings, id: \.self) { finding in
                RetroNotice(tone: .warning) {
                    Text(finding.summary)
                    if let suggestion = finding.suggestion {
                        Text("Suggestion: \(suggestion)").foregroundStyle(Retro.muted)
                    }
                }
            }
        }
    }

    private func tryAnother(isBusy: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            PixelIconView(.note)
            VStack(alignment: .leading, spacing: 4) {
                Text(model.frozenGames.contains(entry.id) ? Self.frozenNote : Self.crashedNote)
                if entry.steamAppID != nil {
                    Text(Self.steamNote).foregroundStyle(Retro.muted)
                }
                Button("Try Another Setup") { model.tryAnotherSetup(for: entry.id) }
                    .buttonStyle(.retroPrimary).disabled(isBusy).padding(.top, 4)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .bevelled(.sunken, fill: Retro.field)
    }
}
