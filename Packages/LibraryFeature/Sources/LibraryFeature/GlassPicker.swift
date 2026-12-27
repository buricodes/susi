import SwiftUI

struct GlassPicker<Value: Hashable>: View {
    struct Option: Hashable {
        let value: Value
        let label: String
    }

    let title: String
    @Binding var selection: Value
    let options: [Option]

    var body: some View {
        Menu {
            ForEach(options, id: \.self) { option in
                Button(option.label) { selection = option.value }
            }
        } label: {
            HStack(spacing: 8) {
                Text(options.first { $0.value == selection }?.label ?? "").lineLimit(1)
                Spacer(minLength: 0)
                GlassIconView(.dropDown).foregroundStyle(Glass.muted)
            }
            .font(Glass.body)
            .foregroundStyle(Glass.ink)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .glassInset(cornerRadius: 10)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .accessibilityLabel(title)
    }
}

struct StripedProgress: View {
    var height: CGFloat = 6
    var colour = Color(hex: 0xF5B547)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            let phase = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.4) / 1.4
            GeometryReader { geometry in
                let width = geometry.size.width * 0.35
                Capsule()
                    .fill(colour)
                    .frame(width: width)
                    .offset(x: (geometry.size.width + width) * phase - width)
            }
        }
        .frame(height: height)
        .background(Glass.raised)
        .clipShape(Capsule())
        .accessibilityLabel("Working")
    }
}
