import CoreModels
import SwiftUI

struct ReportDialog: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let game: GameID?
    @State private var moment = ProblemReport.Moment.starting
    @State private var note = ""
    @State private var report: ProblemReport?

    var body: some View {
        ReportSurface(
            title: "Report a problem", subtitle: "Tell the people who make Susi what went wrong.",
            note: (game == nil
                ? "Susi adds its version and what Mac you have. "
                : "Susi adds the details and log, and removes your name and folders. ")
                + "GitHub reports are public, and you can check yours before you send it.",
            report: report
        ) {
            if game == nil {
                LineField(prompt: "What went wrong?", text: $note, lines: 1...5)
            } else {
                Text("When did it happen?").font(.system(size: 14, weight: .medium))
                ChoiceChips(choices: ProblemReport.Moment.allCases, selection: $moment) { $0.rawValue }
                    .padding(.top, 4)
                LineField(prompt: "Anything else? (optional)", text: $note).padding(.top, 8)
            }
        } actions: {
            Button("Continue on GitHub") { send(report?.address(moment: reportedMoment, note: note)) }
                .buttonStyle(GlassButtonStyle(isPrimary: true, height: 38))
                .keyboardShortcut(.defaultAction)
            Button("Email Instead") { send(report?.emailAddress(moment: reportedMoment, note: note)) }
                .help("Writes an email to \(Contact.email)")
        }
        .task { moment = game.map(model.likelyMoment(of:)) ?? moment }
        .loadsReport(of: game, into: $report)
    }

    private var reportedMoment: ProblemReport.Moment? {
        game == nil ? nil : moment
    }

    private func send(_ address: URL?) {
        navigator.dialog = nil
        model.openToSend(address)
    }
}
