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
    @State private var showsAdded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Report a problem").font(Glass.heading(22))
            Text("Tell the people who make Susi what went wrong.").font(Glass.body).foregroundStyle(Glass.muted)
                .padding(.top, 3)
            Text("When did it happen?").font(.system(size: 14, weight: .medium)).padding(.top, 18)
            moments.padding(.top, 4)
            LineField(prompt: "Anything else? (optional)", text: $note).padding(.top, 8)
            Text(
                "Susi adds the details and log, and removes your name and folders. "
                    + "GitHub reports are public, and you can check yours before you send it."
            )
            .font(Glass.body).foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
            .padding(.top, 16)
            if showsAdded, let report {
                AddedDetails(text: report.addedText).padding(.top, 12)
            }
            actions.padding(.top, 16)
            Button(showsAdded ? "Hide What Susi Adds" : "See What Susi Adds") { showsAdded.toggle() }
                .buttonStyle(QuietButtonStyle())
                .disabled(report == nil)
        }
        .font(.system(size: 14))
        .dialogSurface(title: "Report a problem", width: 440)
        .task {
            moment = model.likelyMoment(of: game)
            do {
                report = try await model.problemReport(for: game)
            } catch {
                navigator.dialog = nil
                model.report(error)
            }
        }
    }

    private var moments: some View {
        HStack(spacing: 2) {
            ForEach(ProblemReport.Moment.allCases, id: \.self) { choice in
                let isChosen = choice == moment
                Button(choice.rawValue) { moment = choice }
                    .buttonStyle(.plain)
                    .font(Glass.bold)
                    .foregroundStyle(isChosen ? Glass.ink : Glass.muted)
                    .padding(.horizontal, 13)
                    .frame(height: 34)
                    .background(isChosen ? Glass.selected : .clear, in: Capsule())
                    .contentShape(Capsule())
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
        .padding(.leading, -13)
    }

    private var actions: some View {
        HStack(spacing: 20) {
            Button("Continue on GitHub") {
                if let address = report?.address(moment: moment, note: note) {
                    openURL(address)
                    navigator.dialog = nil
                }
            }
            .buttonStyle(GlassButtonStyle(isPrimary: true, height: 38))
            .keyboardShortcut(.defaultAction)
            .disabled(report == nil)
            Button("Cancel") { navigator.dialog = nil }
                .buttonStyle(QuietButtonStyle())
                .keyboardShortcut(.cancelAction)
        }
    }
}

private struct LineField: View {
    let prompt: String
    @Binding var text: String
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(prompt, text: $text)
            .textFieldStyle(.plain)
            .focused($isFocused)
            .frame(height: 36)
            .overlay(alignment: .bottom) {
                Rectangle().fill(isFocused ? Glass.ink : Glass.rule).frame(height: 1)
            }
            .animation(.easeOut(duration: 0.15), value: isFocused)
    }
}

private struct AddedDetails: View {
    let text: String

    var body: some View {
        ScrollView {
            Text(text).font(Glass.mono).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: 170)
    }
}
