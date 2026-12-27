import SwiftUI

struct GlassPanel<Content: View, Accessory: View>: View {
    let title: String
    let accessory: Accessory
    let content: Content

    init(title: String, accessory: Accessory, @ViewBuilder content: () -> Content) {
        self.title = title
        self.accessory = accessory
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text(title).font(Glass.heading(18)).lineLimit(1)
                Spacer()
                accessory
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension GlassPanel where Accessory == EmptyView {
    init(title: String, @ViewBuilder content: () -> Content) {
        self.init(title: title, accessory: EmptyView(), content: content)
    }
}

struct GlassGroup<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(Glass.heading(16))
            content
        }
        .padding(.top, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { GlassDivider() }
    }
}

struct GlassRow<Accessory: View>: View {
    let title: String
    let detail: String
    @ViewBuilder let accessory: Accessory

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(Glass.small).foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            accessory.fixedSize()
        }
    }
}

struct GlassNotice<Content: View>: View {
    enum Tone {
        case note
        case warning
        case error

        var icon: GlassIcon {
            switch self {
            case .note: .note
            case .warning: .warning
            case .error: .error
            }
        }

        var tint: Color {
            switch self {
            case .note: Glass.noteTint
            case .warning: Glass.warningTint
            case .error: Glass.errorTint
            }
        }
    }

    let tone: Tone
    var icon: GlassIcon?
    @ViewBuilder let content: Content

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            GlassIconView(icon ?? tone.icon)
            VStack(alignment: .leading, spacing: 4) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .glassInset(fill: tone.tint)
    }
}

struct GlassHint: View {
    let text: String
    var icon = GlassIcon.note

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            GlassIconView(icon)
            Text(text).font(Glass.small).foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct GlassColumnHeader: View {
    let title: String

    var body: some View {
        Text(title).font(.system(size: 12))
            .foregroundStyle(Glass.muted)
            .padding(.horizontal, 8).frame(maxWidth: .infinity, minHeight: 24, alignment: .leading)
    }
}

struct GlassDivider: View {
    var body: some View {
        Rectangle().fill(Glass.rule).frame(height: 1)
    }
}
