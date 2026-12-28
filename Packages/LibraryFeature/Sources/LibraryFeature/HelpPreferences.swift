import SwiftUI

struct HelpPreferences: View {
    @Environment(AppModel.self) private var model
    let navigator: Navigator

    var body: some View {
        GlassPanel(title: "Help") {
            VStack(spacing: 8) {
                HelpRow(name: "Take the tour", detail: "Nine short steps that show where everything is.") {
                    Button("Show Tour") { model.showWelcome() }
                }
                HelpRow(
                    name: "Ask AI", detail: "Ask how something works, in Claude Code, ChatGPT, Claude or Gemini."
                ) {
                    Button("Ask AI…") { navigator.dialog = .ask(nil) }
                }
                HelpRow(name: "Report a problem", detail: "Tell us what went wrong, on GitHub or by email.") {
                    Button("Report…") { navigator.dialog = .report(nil) }
                }
                HelpRow(name: "Contact us", detail: "Questions and ideas are welcome at \(Contact.email).") {
                    Button("Write Email") { model.openToSend(Contact.question) }
                }
                HelpRow(name: "Leave a review", detail: "Tell us what you like and what should change.") {
                    Button("Write Review…") { navigator.dialog = .review }
                }
            }
        }
    }
}

private struct HelpRow<Action: View>: View {
    let name: String
    let detail: String
    @ViewBuilder let action: Action

    var body: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(Glass.bold)
                Text(verbatim: detail).font(Glass.small).foregroundStyle(Glass.muted)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            action.buttonStyle(QuietButtonStyle())
        }
        .frame(minHeight: 44)
    }
}
