import AppKit
import SwiftUI

struct WindowReader: NSViewRepresentable {
    let onWindow: (NSWindow) -> Void

    func makeNSView(context: Context) -> ReaderView {
        let view = ReaderView()
        view.onWindow = onWindow
        return view
    }

    func updateNSView(_ nsView: ReaderView, context: Context) {}

    final class ReaderView: NSView {
        var onWindow: ((NSWindow) -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window {
                onWindow?(window)
            }
        }
    }
}

struct RetroTitleBar: View {
    static let height: CGFloat = 22

    let title: String
    @State private var window: NSWindow?

    var body: some View {
        HStack(spacing: 6) {
            PixelIconView(.app)
            Text("Susi · \(title)").font(Retro.heading(13)).tracking(0.4).foregroundStyle(.white).lineLimit(1)
            Spacer()
            HStack(spacing: 0) {
                control("Minimise", glyph: minimiseGlyph) { window?.miniaturize(nil) }
                control("Zoom", glyph: zoomGlyph) { window?.zoom(nil) }
                control("Close", glyph: PixelIconView(.close)) { window?.performClose(nil) }
                    .padding(.leading, 2)
            }
        }
        .padding(.leading, 6)
        .padding(.trailing, 3)
        .frame(height: Self.height)
        .background(Retro.titleBlue)
        .contentShape(Rectangle())
        .gesture(WindowDragGesture())
        .onTapGesture(count: 2) { window?.zoom(nil) }
        .background(WindowReader { found in configure(found) })
    }

    private var minimiseGlyph: some View {
        Rectangle().fill(Retro.ink).frame(width: 7, height: 2).frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 3)
    }

    private var zoomGlyph: some View {
        Rectangle().strokeBorder(Retro.ink)
            .overlay(alignment: .top) { Rectangle().fill(Retro.ink).frame(height: 2) }
            .frame(width: 9, height: 8)
    }

    private func control(_ name: String, glyph: some View, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            glyph.frame(width: 18, height: 16).bevelled(.raised).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
    }

    private func configure(_ found: NSWindow) {
        window = found
        found.titleVisibility = .hidden
        found.titlebarAppearsTransparent = true
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            found.standardWindowButton(button)?.isHidden = true
        }
    }
}

struct RetroStatusBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 3) {
            cell(message)
            cell("\(model.entries.count) games", width: 120)
            cell("Wine: \(model.defaultRuntimeName ?? "none")", width: 200)
            cell("D3DMetal: \(model.hasD3DMetal ? "imported" : "not imported")", width: 150)
        }
        .frame(height: 20)
        .padding(.top, 2)
    }

    private var message: String {
        let busy = model.entries.filter { model.activity(of: $0.id).isActive }
        guard !busy.isEmpty else {
            return "Ready"
        }
        return busy.map { "\($0.displayName): \(model.activity(of: $0.id).title)" }.joined(separator: " · ")
    }

    private func cell(_ text: String, width: CGFloat? = nil) -> some View {
        Text(text).lineLimit(1).padding(.horizontal, 6)
            .frame(maxWidth: width ?? .infinity, maxHeight: .infinity, alignment: .leading)
            .frame(width: width)
            .bevel(.thin)
    }
}
