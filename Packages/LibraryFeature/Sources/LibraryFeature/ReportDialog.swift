import CoreModels
import SwiftUI

struct ReportDialog: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @Environment(\.openURL) private var openURL
    let game: GameID
    @State private var moment = ProblemReport.Moment.starting
    @State private var note = ""
    @State private var report: ProblemReport?

    var body: some View {
        ReportSurface(
            title: "Report a problem", subtitle: "Tell the people who make Susi what went wrong.",
            note: "Susi adds the details and log, and removes your name and folders. "
                + "GitHub reports are public, and you can check yours before you send it.",
            report: report
        ) {
            Text("When did it happen?").font(.system(size: 14, weight: .medium))
            ChoiceChips(choices: ProblemReport.Moment.allCases, selection: $moment) { $0.rawValue }.padding(.top, 4)
            LineField(prompt: "Anything else? (optional)", text: $note).padding(.top, 8)
        } actions: {
            Button("Continue on GitHub") { send(report?.address(moment: moment, note: note)) }
                .buttonStyle(GlassButtonStyle(isPrimary: true, height: 38))
                .keyboardShortcut(.defaultAction)
            Button("Email Instead") { send(report?.emailAddress(moment: moment, note: note)) }
                .help("Writes an email to \(ProblemReport.email)")
        }
        .task { moment = model.likelyMoment(of: game) }
        .loadsReport(of: game, into: $report)
    }

    private func send(_ address: URL?) {
        guard let address else {
            return
        }
        navigator.dialog = nil
        openURL(address) { isOpened in
            if !isOpened {
                model.problem = "Nothing on this Mac could open the report. Write to \(ProblemReport.email) instead."
            }
        }
    }
}
