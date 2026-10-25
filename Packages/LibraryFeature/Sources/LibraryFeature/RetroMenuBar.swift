import SwiftUI

struct RetroMenuItem: Identifiable {
    let id = UUID()
    let label: String
    var shortcut = ""
    var isEnabled = true
    var isSeparator = false
    var action: () -> Void = {}

    static var separator: RetroMenuItem {
        RetroMenuItem(label: "", isSeparator: true)
    }
}

struct RetroMenuBar: View {
    static let coordinateSpace = "window"

    @Environment(Navigator.self) private var navigator

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Navigator.Menu.allCases, id: \.self) { menu in
                title(menu)
            }
            Spacer()
        }
        .padding(.horizontal, 4)
        .frame(height: 22)
        .overlay(alignment: .bottom) { RetroDivider() }
    }

    private func title(_ menu: Navigator.Menu) -> some View {
        let isOpen = navigator.openMenu == menu
        return Button {
            navigator.openMenu = isOpen ? nil : menu
        } label: {
            HStack(spacing: 0) {
                Text(menu.title.prefix(1)).underline()
                Text(menu.title.dropFirst())
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .foregroundStyle(isOpen ? .white : Retro.ink)
            .background(isOpen ? Retro.teal : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onGeometryChange(for: CGRect.self) {
            $0.frame(in: .named(Self.coordinateSpace))
        } action: {
            navigator.menuFrames[menu] = $0
        }
    }
}

struct RetroMenuDropdown: View {
    @Environment(Navigator.self) private var navigator
    let items: [RetroMenuItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(items) { item in
                if item.isSeparator {
                    RetroDivider().padding(.vertical, 3).padding(.horizontal, 2)
                } else {
                    row(item)
                }
            }
        }
        .padding(3)
        .frame(minWidth: 240)
        .fixedSize()
        .bevelled(.raised)
        .dropShadow(offset: 3)
    }

    private func row(_ item: RetroMenuItem) -> some View {
        Button {
            navigator.openMenu = nil
            item.action()
        } label: {
            HStack(spacing: 16) {
                Text(item.label)
                Spacer()
                Text(item.shortcut)
            }
            .padding(.horizontal, 20)
            .frame(height: 22)
            .contentShape(Rectangle())
        }
        .buttonStyle(RetroMenuRowStyle())
        .disabled(!item.isEnabled)
    }
}

private struct RetroMenuRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        RetroMenuRow(configuration: configuration)
    }
}

private struct RetroMenuRow: View {
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false
    let configuration: ButtonStyleConfiguration

    var body: some View {
        configuration.label
            .foregroundStyle(!isEnabled ? Retro.disabled : isHovered ? .white : Retro.ink)
            .background(isHovered && isEnabled ? Retro.teal : .clear)
            .onHover { isHovered = $0 }
    }
}
