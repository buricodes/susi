import CoreModels
import SwiftUI

struct ReportSurface<Content: View, Actions: View>: View {
    let title: String
    let subtitle: String
    let note: String
    let report: ProblemReport?
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions
    @State private var showsAdded = false

    var body: some View {
        FormSurface(title: title, subtitle: subtitle) {
            content
            FormNote(text: note)
            if showsAdded, let report {
                AddedDetails(text: report.addedText).padding(.top, 12)
            }
        } actions: {
            actions.disabled(report == nil)
        } footer: {
            Button(showsAdded ? "Hide What Susi Adds" : "See What Susi Adds") { showsAdded.toggle() }
                .disabled(report == nil)
        }
    }
}

struct FormSurface<Content: View, Actions: View, Footer: View>: View {
    @Environment(Navigator.self) private var navigator
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(Glass.heading(22))
            Text(subtitle).font(Glass.body).foregroundStyle(Glass.muted).padding(.top, 3).padding(.bottom, 18)
            content
            HStack(spacing: 20) {
                actions
                Button("Cancel") { navigator.dialog = nil }.keyboardShortcut(.cancelAction)
            }
            .padding(.top, 16)
            footer
        }
        .buttonStyle(QuietButtonStyle())
        .font(.system(size: 14))
        .dialogSurface(title: title, width: 440)
    }
}

struct FormNote: View {
    let text: String

    var body: some View {
        Text(text).font(Glass.body).foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
            .padding(.top, 16)
    }
}

struct ChoiceChips<Choice: Hashable>: View {
    let choices: [Choice]
    @Binding var selection: Choice
    let title: (Choice) -> String

    var body: some View {
        HStack(spacing: 2) {
            ForEach(choices, id: \.self) { choice in
                let isChosen = choice == selection
                Button(title(choice)) { selection = choice }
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
}

struct LineField: View {
    let prompt: String
    @Binding var text: String
    var lines = 1...1
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(prompt, text: $text, axis: lines.upperBound > 1 ? .vertical : .horizontal)
            .textFieldStyle(.plain)
            .lineLimit(lines)
            .focused($isFocused)
            .padding(.vertical, 9)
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

private struct ReportLoader: ViewModifier {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let game: GameID?
    @Binding var report: ProblemReport?

    func body(content: Content) -> some View {
        content.task {
            do {
                report = try await model.problemReport(for: game)
            } catch {
                navigator.dialog = nil
                model.report(error)
            }
        }
    }
}

extension View {
    func loadsReport(of game: GameID?, into report: Binding<ProblemReport?>) -> some View {
        modifier(ReportLoader(game: game, report: report))
    }
}
