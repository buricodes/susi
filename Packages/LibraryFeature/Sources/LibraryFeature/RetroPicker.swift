import SwiftUI

struct RetroPicker<Value: Hashable>: View {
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
            HStack(spacing: 4) {
                Text(options.first { $0.value == selection }?.label ?? "").lineLimit(1)
                Spacer(minLength: 0)
                PixelIconView(.dropDown).frame(width: 16, height: 18).bevelled(.raised)
            }
            .font(Retro.body)
            .foregroundStyle(Retro.ink)
            .padding(.leading, 4)
            .padding(.trailing, 2)
            .frame(height: 22)
            .bevelled(.sunken, fill: Retro.field)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .accessibilityLabel(title)
    }
}

struct StripedProgress: View {
    var height: CGFloat = 18

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20)) { timeline in
            let offset = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.2) / 1.2
            GeometryReader { geometry in
                let width = geometry.size.width * 0.35
                Canvas { context, size in
                    let start = (size.width + width) * offset - width
                    var stripe = max(0, start)
                    while stripe < min(size.width, start + width) {
                        context.fill(
                            Path(CGRect(x: stripe, y: 0, width: min(10, size.width - stripe), height: size.height)),
                            with: .color(Retro.teal))
                        stripe += 12
                    }
                }
            }
        }
        .padding(2)
        .frame(height: height)
        .bevelled(.sunken, fill: Retro.field)
        .accessibilityLabel("Working")
    }
}
