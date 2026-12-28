import SwiftUI

struct ReviewDialog: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var stars = 0
    @State private var note = ""

    var body: some View {
        FormSurface(title: "Leave a review", subtitle: "It helps us decide what to fix and build next.") {
            Text("How is Susi working for you?").font(.system(size: 14, weight: .medium))
            StarPicker(stars: $stars).padding(.top, 4)
            LineField(prompt: "What should we know? (optional)", text: $note, lines: 1...5).padding(.top, 8)
            FormNote(text: "Susi writes the email for you. Nothing is sent until you send it there.")
        } actions: {
            Button("Write Email", action: write)
                .buttonStyle(GlassButtonStyle(isPrimary: true, height: 38))
                .keyboardShortcut(.defaultAction)
                .disabled(stars == 0)
        } footer: {
            if let page = Contact.sourcePage {
                Link("Star Susi on GitHub", destination: page)
            }
        }
    }

    private func write() {
        navigator.dialog = nil
        model.openToSend(
            Contact.review(stars: stars, note: note, version: model.currentVersion ?? AppModel.developmentVersion))
    }
}

private struct StarPicker: View {
    static let choices = 1...5

    @Binding var stars: Int

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Self.choices, id: \.self) { choice in
                Button {
                    stars = choice
                } label: {
                    Image(systemName: choice <= stars ? "star.fill" : "star")
                        .font(.system(size: 20))
                        .foregroundStyle(choice <= stars ? Glass.ink : Glass.muted)
                        .frame(width: 34, height: 38)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(choice == 1 ? "1 star" : "\(choice) stars")
                .accessibilityAddTraits(choice == stars ? .isSelected : [])
            }
        }
        .padding(.leading, -5)
    }
}
