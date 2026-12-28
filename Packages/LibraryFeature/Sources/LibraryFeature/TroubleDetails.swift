import CoreModels
import SwiftUI

struct TroubleDetails: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry
    let trouble: GameTrouble
    @State private var trials: [SetupTrial] = []

    var body: some View {
        HStack(alignment: .top, spacing: 40) {
            if model.canTryAnotherSetup(entry.id), !trials.isEmpty {
                GlassGroup(title: "What Susi has tried") {
                    ForEach(Array(trials.enumerated()), id: \.element.id) { index, trial in
                        row(trial, number: index + 1)
                    }
                }
            }
            found
        }
        .task(id: entry) { trials = await model.setupTrials(of: entry) }
    }

    private func row(_ trial: SetupTrial, number: Int) -> some View {
        GlassRow(title: "Setup \(number)", detail: detail(of: trial.state)) {
            if trial.state == .current, !model.activity(of: entry.id).isActive {
                Button("Play Again") { model.play(entry.id) }.buttonStyle(QuietButtonStyle())
            } else if trial.state == .next {
                Text("Next").foregroundStyle(Glass.muted)
            }
        }
        .help("Graphics: \(trial.backend.displayName)")
    }

    private func detail(of state: SetupTrial.State) -> String {
        switch state {
        case .current: trouble.title
        case .failed: "Did not work"
        case .next, .untried: "Not tried yet"
        }
    }

    private var found: some View {
        let findings = model.lastLaunches[entry.id]?.findings ?? []
        let actions = GameActions(model: model, navigator: navigator)
        return GlassGroup(title: "What Susi found") {
            ForEach(findings, id: \.self) { finding in
                GlassRow(title: finding.summary, detail: finding.suggestion ?? "") { EmptyView() }
            }
            if findings.isEmpty {
                Text("Nothing stood out.").foregroundStyle(Glass.muted)
            }
            if actions.hasLogs(entry.id) {
                GlassRow(title: "Full log", detail: "Private details removed") {
                    Button("Show in Finder") { actions.showLogs(entry.id) }.buttonStyle(QuietButtonStyle())
                }
            }
        }
    }
}
