import SwiftUI

struct SupportLink: View {
    static let page = URL(string: "https://buymeacoffee.com/buricodes")

    @State private var isHovered = false

    var body: some View {
        if let page = Self.page {
            Link(destination: page) {
                HStack(spacing: 12) {
                    GlassIconView(.coffee.sized(17))
                    Text("Buy me a coffee").font(.system(size: 14, weight: .medium))
                    Spacer(minLength: 0)
                    Image(systemName: "arrow.up.right").font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Glass.faint)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 12)
                .frame(height: 38)
                .foregroundStyle(isHovered ? Glass.ink : Glass.ink.opacity(0.8))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(isHovered ? Glass.selected : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .onHover { isHovered = $0 }
            .help("Opens buymeacoffee.com in your browser")
        }
    }
}
