import SwiftUI

struct RetroDialogButton: Identifiable {
    let id = UUID()
    let label: String
    var isPrimary = false
    var isEnabled = true
    var role: ButtonRole?
    let action: () -> Void
}

struct RetroDialog<Content: View>: View {
    let title: String
    var width: CGFloat = 480
    let buttons: [RetroDialogButton]
    var isClosable = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(title).font(Retro.bold).foregroundStyle(.white).lineLimit(1)
                Spacer()
                if isClosable, let close = buttons.first {
                    Button(action: close.action) {
                        PixelIconView(.close).frame(width: 16, height: 14).bevelled(.raised)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close")
                }
            }
            .padding(.leading, 6)
            .padding(.trailing, 3)
            .frame(height: 20)
            .background(Retro.titleBlue)
            content
            if !buttons.isEmpty {
                HStack(spacing: 6) {
                    Spacer()
                    ForEach(buttons) { button in
                        Button(button.label, role: button.role, action: button.action)
                            .buttonStyle(RetroButtonStyle(isPrimary: button.isPrimary))
                            .frame(minWidth: 80)
                            .disabled(!button.isEnabled)
                            .keyboardShortcut(button.isPrimary ? .defaultAction : nil)
                    }
                }
                .padding([.horizontal, .bottom], 12)
            }
        }
        .padding(3)
        .frame(width: width)
        .bevelled(.raised)
        .dropShadow(offset: 4)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isModal)
    }
}

struct DialogMessage: View {
    let icon: PixelIcon
    let headline: String?
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            PixelIconView(icon)
            VStack(alignment: .leading, spacing: 6) {
                if let headline {
                    Text(headline).font(Retro.bold)
                }
                Text(text).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(EdgeInsets(top: 16, leading: 12, bottom: 12, trailing: 12))
    }
}
