import AppKit
import SwiftUI

private struct TourTargetKey: PreferenceKey {
    static let defaultValue: [TourTarget: Anchor<CGRect>] = [:]

    static func reduce(value: inout [TourTarget: Anchor<CGRect>], nextValue: () -> [TourTarget: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, new in new }
    }
}

extension View {
    func tourTarget(_ target: TourTarget) -> some View {
        anchorPreference(key: TourTargetKey.self, value: .bounds) { [target: $0] }
    }

    func tourOverlay(isShown: Bool) -> some View {
        accessibilityHidden(isShown)
            .overlayPreferenceValue(TourTargetKey.self) { targets in
                if isShown {
                    GeometryReader { geometry in
                        TourOverlay(size: geometry.size) { targets[$0].map { geometry[$0] } }
                    }
                    .transition(.opacity)
                }
            }
    }
}

enum TourPlacement {
    static let margin: CGFloat = 16
    static let gap: CGFloat = 18
    static let padding: CGFloat = 8

    static func lit(_ target: CGRect?, in size: CGSize) -> CGRect? {
        guard let target else {
            return nil
        }
        let visible = target.insetBy(dx: -padding, dy: -padding)
            .intersection(CGRect(origin: .zero, size: size).insetBy(dx: padding, dy: padding))
        return visible.isEmpty ? nil : visible
    }

    static func card(_ card: CGSize, beside lit: CGRect?, in size: CGSize) -> CGPoint {
        guard let lit else {
            return CGPoint(x: (size.width - card.width) / 2, y: (size.height - card.height) / 2)
        }
        if lit.maxX + gap + card.width + margin <= size.width {
            return CGPoint(
                x: lit.maxX + gap, y: clamped(lit.midY - card.height / 2, to: size.height - card.height))
        }
        let left = clamped(lit.minX, to: size.width - card.width)
        let above = lit.minY - gap - card.height
        let vertical = above >= margin ? above : clamped(lit.maxY + gap, to: size.height - card.height)
        return CGPoint(x: left, y: vertical)
    }

    private static func clamped(_ value: CGFloat, to limit: CGFloat) -> CGFloat {
        max(margin, min(value, limit - margin))
    }
}

private struct Spotlight: Shape {
    var lit: CGRect

    var animatableData: CGRect.AnimatableData {
        get { lit.animatableData }
        set { lit.animatableData = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        path.addRoundedRect(in: lit, cornerSize: CGSize(width: 18, height: 18), style: .continuous)
        return path
    }
}

private struct TourOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(Navigator.self) private var navigator
    let size: CGSize
    let frame: (TourTarget) -> CGRect?
    @State private var cardSize = CGSize(width: 340, height: 205)

    var body: some View {
        let step = TourStep.all[navigator.tourStep]
        let lit = TourPlacement.lit(step.target.flatMap(frame), in: size)
        let origin = TourPlacement.card(cardSize, beside: lit, in: size)
        ZStack(alignment: .topLeading) {
            Spotlight(lit: lit ?? CGRect(x: size.width / 2, y: size.height / 2, width: 0, height: 0))
                .fill(Color(hex: 0x08090E).opacity(0.62), style: FillStyle(eoFill: true))
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
            TourCard(step: step, width: step.target == nil ? 420 : 340)
                .onGeometryChange(for: CGSize.self) {
                    $0.size
                } action: {
                    cardSize = $0
                }
                .offset(x: origin.x, y: origin.y)
        }
        .animation(reduceMotion ? nil : Glass.motion, value: lit)
        .animation(reduceMotion ? nil : Glass.motion, value: cardSize)
    }
}

private struct TourCard: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let step: TourStep
    let width: CGFloat
    @State private var picture: NSImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isFirst {
                Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(width: 64, height: 64)
                    .accessibilityHidden(true).padding(.bottom, 14)
            }
            if isLast, let picture {
                Color.clear.aspectRatio(picture.size, contentMode: .fit)
                    .overlay { Image(nsImage: picture).resizable().scaledToFill() }
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true).padding(.bottom, 14)
            }
            Text("\(navigator.tourStep + 1) of \(TourStep.all.count)").font(Glass.body)
                .foregroundStyle(Glass.muted).monospacedDigit()
            Text(step.title).font(Glass.heading(22)).padding(.top, 4)
            Text(step.text).font(.system(size: 15)).lineSpacing(3).foregroundStyle(Glass.ink.opacity(0.86))
                .fixedSize(horizontal: false, vertical: true).padding(.top, 6)
            buttons.padding(.top, 16)
        }
        .dialogSurface(title: step.title, width: width)
        .task(id: isLast) {
            if isLast {
                picture = await model.picture(.wide, of: .notInstalled(TourEnding.firstGame))
            }
        }
    }

    private var isFirst: Bool {
        navigator.tourStep == 0
    }

    private var isLast: Bool {
        navigator.tourStep == TourStep.all.count - 1
    }

    private var buttons: some View {
        HStack(spacing: 20) {
            Button(isFirst ? "Start" : isLast ? model.tourEnding.label : "Next") {
                if isLast {
                    finish(with: model.tourEnding)
                } else {
                    navigator.tourStep += 1
                }
            }
            .buttonStyle(GlassButtonStyle(isPrimary: true, height: 38))
            .keyboardShortcut(.defaultAction)
            if !isFirst {
                Button("Back") { navigator.tourStep -= 1 }
            }
            Spacer(minLength: 0)
            Button(isLast ? "Open Library" : "Skip") { close() }.keyboardShortcut(.cancelAction)
        }
        .buttonStyle(QuietButtonStyle())
    }

    private func close() {
        model.finishWelcome()
        navigator.show(.library)
    }

    private func finish(with ending: TourEnding) {
        close()
        switch ending {
        case .getWine: navigator.show(.runtimes)
        case .setUpSteam: navigator.dialog = .setUp(.steam)
        case .install: model.installSteamGame(TourEnding.firstGame.appID)
        case .showGame(let game): navigator.open(game)
        }
    }
}

struct TourPage: View {
    static let heroHeight: CGFloat = 400

    @Environment(AppModel.self) private var model
    let scene: TourStep.Scene
    @State private var examples = TourExamples()
    @State private var navigator = Navigator()

    var body: some View {
        Group {
            switch scene {
            case .library:
                LibraryPage().environment(model.hasGamesForTour ? model : examples.library)
            case .beforeInstalling:
                page(.notInstalled(TourExamples.warned))
            case .installed:
                page(.game(TourExamples.playable))
            case .crashed:
                page(.game(TourExamples.crashed))
            }
        }
        .environment(navigator)
    }

    private func page(_ item: LibraryItem) -> some View {
        ItemPage(item: item, heroHeight: Self.heroHeight) { EmptyView() }.id(item.id).environment(examples.games)
    }
}
