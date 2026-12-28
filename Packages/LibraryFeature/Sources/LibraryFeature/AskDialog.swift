import AppKit
import CoreModels
import SwiftUI

struct AskDialog: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let game: GameID?
    let hasClaudeCode: Bool
    @State private var assistant: Assistant
    @State private var question = ""
    @State private var report: ProblemReport?

    init(game: GameID?, remembered: String?, hasClaudeCode: Bool = Assistant.hasClaudeCode) {
        self.game = game
        self.hasClaudeCode = hasClaudeCode
        _assistant = State(initialValue: Assistant.preferred(remembered, hasClaudeCode: hasClaudeCode))
    }

    var body: some View {
        ReportSurface(
            title: "Ask AI",
            subtitle: hasClaudeCode
                ? "Susi found Claude Code on this Mac." : "Susi has no AI of its own, so it opens the one you use.",
            note: note, report: report
        ) {
            Text("Who do you want to ask?").font(.system(size: 14, weight: .medium))
            ChoiceChips(choices: Assistant.offered(hasClaudeCode: hasClaudeCode), selection: $assistant) { $0.title }
                .padding(.top, 4)
            Text("Your question").foregroundStyle(Glass.muted).padding(.top, 14)
            LineField(prompt: "For example, how do I add a game?", text: $question, lines: 2...4)
        } actions: {
            Button(assistant == .claudeCode ? "Open Claude Code" : "Copy and Open \(assistant.title)", action: ask)
                .buttonStyle(GlassButtonStyle(isPrimary: true, height: 38))
                .keyboardShortcut(.defaultAction)
                .disabled(hasNoQuestion)
            Button("Just Copy") {
                copy()
                navigator.dialog = nil
            }
            .disabled(hasNoQuestion)
        }
        .loadsReport(of: game, into: $report)
        .onChange(of: report?.suggestedQuestion) { _, suggestion in question = suggestion ?? "" }
    }

    private var hasNoQuestion: Bool {
        question.allSatisfy(\.isWhitespace)
    }

    private var note: String {
        let added =
            game == nil
            ? "Susi adds its version and what Mac you have. "
            : "Susi adds the details and log, and removes your name and folders. "
        guard assistant != .claudeCode else {
            return added + "Nothing is sent until you press Return in Claude Code."
        }
        return added + "It copies everything for you. Paste it into \(assistant.title) with ⌘V. "
            + "Nothing is sent until you send it there."
    }

    private func ask() {
        model.remember(assistant)
        navigator.dialog = nil
        if assistant == .claudeCode {
            let address = report?.claudeCodeAddress(question: question, logs: game.flatMap(model.logs(of:)))
            if address.map(NSWorkspace.shared.open) != true {
                model.problem = "Claude Code did not open. Choose Ask AI again, then Just Copy."
            }
        } else {
            copy()
            if !assistant.open() {
                model.problem = "\(assistant.title) did not open. Your question is copied, so you can paste it there."
            }
        }
    }

    private func copy() {
        if let report {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(report.prompt(question: question), forType: .string)
        }
    }
}
