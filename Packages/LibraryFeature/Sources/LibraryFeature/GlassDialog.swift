import SwiftUI

struct GlassDialogButton: Identifiable {
    let id = UUID()
    let label: String
    var isPrimary = false
    var isEnabled = true
    var role: ButtonRole?
    let action: () -> Void
}

struct GlassDialog<Content: View>: View {
    let title: String
    var width: CGFloat = 480
    let buttons: [GlassDialogButton]
    var isClosable = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                Text(title).font(Glass.heading(22)).lineLimit(2)
                Spacer()
                if isClosable, let close = buttons.first {
                    Button(action: close.action) {
                        GlassIconView(.close)
                            .frame(width: 28, height: 28)
                            .background(Glass.raised, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close")
                }
            }
            content
            if !buttons.isEmpty {
                HStack(spacing: 10) {
                    Spacer()
                    ForEach(buttons) { button in
                        Button(button.label, role: button.role, action: button.action)
                            .buttonStyle(GlassButtonStyle(isPrimary: button.isPrimary, height: 38))
                            .frame(minWidth: 80)
                            .disabled(!button.isEnabled)
                            .keyboardShortcut(button.isPrimary ? .defaultAction : nil)
                    }
                }
            }
        }
        .dialogSurface(title: title, width: width)
    }
}

extension View {
    func dialogSurface(title: String, width: CGFloat) -> some View {
        self
            .padding(26)
            .frame(width: width)
            .background(Color(hex: 0x161822).opacity(0.86), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .glassSurface(cornerRadius: 26)
            .shadow(color: .black.opacity(0.55), radius: 40, y: 20)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(title)
            .accessibilityAddTraits(.isModal)
    }
}

struct DialogMessage: View {
    let icon: GlassIcon
    let headline: String?
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            GlassIconView(icon)
            VStack(alignment: .leading, spacing: 6) {
                if let headline {
                    Text(headline).font(Glass.bold)
                }
                Text(text).foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}
