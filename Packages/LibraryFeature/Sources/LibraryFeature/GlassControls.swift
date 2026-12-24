import SwiftUI

struct GlassButtonStyle: ButtonStyle {
    var isPrimary = false
    var height: CGFloat = 30
    var width: CGFloat?

    func makeBody(configuration: Configuration) -> some View {
        GlassButtonBody(configuration: configuration, isPrimary: isPrimary, height: height, width: width)
    }
}

private struct GlassButtonBody: View {
    @Environment(\.isEnabled) private var isEnabled
    let configuration: ButtonStyleConfiguration
    let isPrimary: Bool
    let height: CGFloat
    let width: CGFloat?

    var body: some View {
        configuration.label
            .font(Glass.bold)
            .foregroundStyle(isPrimary ? Glass.primaryText : Glass.ink)
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(width: width)
            .frame(minHeight: height)
            .background(isPrimary ? Glass.primaryFill : Glass.raised, in: Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

struct QuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        QuietButtonBody(configuration: configuration)
    }
}

private struct QuietButtonBody: View {
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false
    let configuration: ButtonStyleConfiguration

    var body: some View {
        configuration.label
            .font(Glass.bold)
            .foregroundStyle(Glass.ink)
            .frame(minHeight: 34)
            .opacity(isEnabled ? (configuration.isPressed ? 0.6 : isHovered ? 1 : 0.8) : 0.4)
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
    }
}

extension ButtonStyle where Self == GlassButtonStyle {
    static var glass: GlassButtonStyle { GlassButtonStyle() }
    static var glassPrimary: GlassButtonStyle { GlassButtonStyle(isPrimary: true) }
}

struct GlassIconButton: View {
    let icon: GlassIcon
    let help: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            GlassIconView(icon)
                .foregroundStyle(isSelected ? Glass.ink : Glass.muted)
                .frame(width: 34, height: 34)
                .background(isSelected ? Glass.selected : .clear, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct GlassChoice: View {
    @Environment(\.isEnabled) private var isEnabled
    let label: String
    let isSelected: Bool
    var isMonospaced = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Circle()
                    .strokeBorder(isSelected ? Glass.ink : Glass.faint, lineWidth: 1.5)
                    .overlay { Circle().fill(isSelected ? Glass.ink : .clear).padding(4) }
                    .frame(width: 16, height: 16)
                Text(label).font(isMonospaced ? Glass.mono : Glass.body)
            }
            .foregroundStyle(Glass.ink)
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct GlassCheckbox<Label: View>: View {
    @Environment(\.isEnabled) private var isEnabled
    @Binding var isOn: Bool
    @ViewBuilder let label: Label

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(alignment: .center, spacing: 12) {
                label.frame(maxWidth: .infinity, alignment: .leading)
                Capsule()
                    .fill(isOn ? Glass.primaryFill : Glass.raised)
                    .overlay(alignment: isOn ? .trailing : .leading) {
                        Circle().fill(isOn ? Glass.primaryText : Glass.ink).padding(3)
                    }
                    .overlay { Capsule().strokeBorder(isOn ? .clear : Glass.rule) }
                    .frame(width: 38, height: 22)
                    .animation(.easeOut(duration: 0.15), value: isOn)
            }
            .foregroundStyle(Glass.ink)
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

struct GlassFieldModifier: ViewModifier {
    var isMonospaced = false

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .font(isMonospaced ? Glass.mono : Glass.body)
            .foregroundStyle(Glass.ink)
            .padding(.horizontal, 10)
            .frame(height: 32)
            .glassInset(cornerRadius: 10)
    }
}

extension View {
    func glassField(monospaced: Bool = false) -> some View {
        modifier(GlassFieldModifier(isMonospaced: monospaced))
    }
}

struct StatusDot: View {
    let kind: GameActivity.Kind
    var size: CGFloat = 7

    var body: some View {
        Circle().fill(Glass.colour(of: kind)).frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
