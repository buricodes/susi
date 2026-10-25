import SwiftUI

struct RetroPanel<Content: View, Accessory: View>: View {
    let title: String
    let accessory: Accessory
    let content: Content

    init(title: String, accessory: Accessory, @ViewBuilder content: () -> Content) {
        self.title = title
        self.accessory = accessory
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title.uppercased()).font(Retro.heading(13)).tracking(0.8).lineLimit(1)
                Spacer()
                accessory
            }
            .foregroundStyle(Retro.headerText)
            .padding(.horizontal, 8)
            .frame(height: 24)
            .background(Retro.headerTeal)
            content
        }
        .background(Retro.panel)
        .border(Retro.headerTeal)
    }
}

extension RetroPanel where Accessory == EmptyView {
    init(title: String, @ViewBuilder content: () -> Content) {
        self.init(title: title, accessory: EmptyView(), content: content)
    }
}

struct RetroGroup<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            content
        }
        .padding(EdgeInsets(top: 14, leading: 12, bottom: 12, trailing: 12))
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(Rectangle().strokeBorder(Retro.disabled))
        .overlay(alignment: .topLeading) {
            Text(title).font(Retro.bold).padding(.horizontal, 4).background(Retro.panel).offset(x: 8, y: -8)
        }
        .padding(.top, 8)
    }
}

struct RetroNotice<Content: View>: View {
    enum Tone {
        case note
        case warning
        case error

        var icon: PixelIcon {
            switch self {
            case .note: .note
            case .warning: .warning
            case .error: .error
            }
        }

        var tint: Color {
            switch self {
            case .note: Retro.field
            case .warning: Retro.warningTint
            case .error: Retro.errorTint
            }
        }
    }

    let tone: Tone
    var icon: PixelIcon?
    @ViewBuilder let content: Content

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            PixelIconView(icon ?? tone.icon)
            VStack(alignment: .leading, spacing: 4) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(8)
        .background(tone.tint)
        .bevel(.thin)
    }
}

struct RetroHint: View {
    let text: String
    var icon = PixelIcon.note

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            PixelIconView(icon)
            Text(text).foregroundStyle(Retro.muted).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct RetroWell: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(2).frame(maxWidth: .infinity, alignment: .leading).bevelled(.sunken, fill: Retro.field)
    }
}

struct RetroColumnHeader: View {
    let title: String

    var body: some View {
        Text(title).padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 20, alignment: .leading)
            .bevelled(.raised)
    }
}

struct RetroDivider: View {
    var body: some View {
        Rectangle().fill(.clear).frame(height: 2).bevel(.thin)
    }
}

extension View {
    func well() -> some View {
        modifier(RetroWell())
    }
}
