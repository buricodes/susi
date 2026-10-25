import SwiftUI

struct RetroButtonStyle: ButtonStyle {
    var isPrimary = false
    var height: CGFloat = 24
    var width: CGFloat?

    func makeBody(configuration: Configuration) -> some View {
        RetroButtonBody(configuration: configuration, isPrimary: isPrimary, height: height, width: width)
    }
}

private struct RetroButtonBody: View {
    @Environment(\.isEnabled) private var isEnabled
    let configuration: ButtonStyleConfiguration
    let isPrimary: Bool
    let height: CGFloat
    let width: CGFloat?

    var body: some View {
        configuration.label
            .font(isPrimary ? Retro.bold : Retro.body)
            .foregroundStyle(foreground)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .frame(width: width)
            .frame(minHeight: height)
            .bevelled(bevel, fill: fill)
            .opacity(isPrimary && !isEnabled ? 0.5 : 1)
            .contentShape(Rectangle())
    }

    private var bevel: Bevel {
        configuration.isPressed ? .pressed : isPrimary ? .teal : .raised
    }

    private var fill: Color {
        isPrimary ? Retro.teal : configuration.isPressed ? Retro.pressedFace : Retro.face
    }

    private var foreground: Color {
        guard isEnabled else {
            return isPrimary ? .white : Retro.disabled
        }
        return isPrimary ? .white : Retro.ink
    }
}

extension ButtonStyle where Self == RetroButtonStyle {
    static var retro: RetroButtonStyle { RetroButtonStyle() }
    static var retroPrimary: RetroButtonStyle { RetroButtonStyle(isPrimary: true) }
}

struct RetroIconButton: View {
    let icon: PixelIcon
    let help: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            PixelIconView(icon)
                .frame(width: 30, height: 30)
                .bevelled(isSelected ? .pressed : .raised, fill: isSelected ? Retro.pressedFace : Retro.face)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct RetroChoice: View {
    @Environment(\.isEnabled) private var isEnabled
    let label: String
    let isSelected: Bool
    var isMonospaced = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Circle().fill(Retro.field)
                    .overlay(Circle().strokeBorder(Retro.disabled))
                    .overlay(Circle().fill(isSelected ? Retro.ink : .clear).frame(width: 5, height: 5))
                    .frame(width: 13, height: 13)
                Text(label).font(isMonospaced ? Retro.mono : Retro.body)
            }
            .foregroundStyle(isEnabled ? Retro.ink : Retro.disabled)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct RetroCheckbox<Label: View>: View {
    @Environment(\.isEnabled) private var isEnabled
    @Binding var isOn: Bool
    @ViewBuilder let label: Label

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                ZStack {
                    if isOn {
                        PixelIconView(.check)
                    }
                }
                .frame(width: 13, height: 13)
                .bevelled(.sunken, fill: Retro.field)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 3 }
                label
            }
            .foregroundStyle(isEnabled ? Retro.ink : Retro.disabled)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

struct RetroFieldModifier: ViewModifier {
    var isMonospaced = false

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .font(isMonospaced ? Retro.mono : Retro.body)
            .foregroundStyle(Retro.ink)
            .padding(.horizontal, 6)
            .frame(height: 22)
            .bevelled(.sunken, fill: Retro.field)
    }
}

extension View {
    func retroField(monospaced: Bool = false) -> some View {
        modifier(RetroFieldModifier(isMonospaced: monospaced))
    }
}

struct StatusDot: View {
    let kind: GameActivity.Kind
    var size: CGFloat = 7

    var body: some View {
        Rectangle().fill(Retro.colour(of: kind)).frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
