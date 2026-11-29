import CoreModels
import SwiftUI

enum HeroSlide: Equatable, Identifiable {
    case game(LibraryEntry)
    case popular(PopularGame)

    static let popularLimit = 5

    var id: String {
        switch self {
        case .game(let entry): "game-\(entry.id.rawValue)"
        case .popular(let game): "popular-\(game.appID)"
        }
    }

    static func slides(featured: LibraryEntry?, popular: [PopularGame]) -> [HeroSlide] {
        (featured.map { [.game($0)] } ?? []) + popular.prefix(popularLimit).map(HeroSlide.popular)
    }
}

struct LibraryHero: View {
    static let interval = Duration.seconds(7)
    static let searchNotch = CGSize(width: 318, height: 58)
    static let cornerRadius: CGFloat = 26

    let slides: [HeroSlide]
    @State private var index = 0
    @State private var isHovered = false

    var body: some View {
        let current = slides[index % slides.count]
        ZStack(alignment: .bottomLeading) {
            switch current {
            case .game(let entry): GameSlide(entry: entry)
            case .popular(let game): PopularSlide(game: game)
            }
        }
        .id(current.id)
        .transition(.opacity)
        .overlay(alignment: .bottomTrailing) {
            if slides.count > 1 {
                pager.padding(24)
            }
        }
        .frame(height: 400)
        .clipShape(shape)
        .overlay { shape.stroke(Glass.rule, lineWidth: 1) }
        .shadow(color: .black.opacity(0.45), radius: 30, y: 16)
        .overlay(alignment: .topTrailing) {
            SearchField().frame(width: Self.searchNotch.width - 14, height: Self.searchNotch.height - 14)
        }
        .onHover { isHovered = $0 }
        .task(id: isHovered) {
            while !isHovered, slides.count > 1, (try? await Task.sleep(for: Self.interval)) != nil {
                step(1)
            }
        }
    }

    private var shape: NotchedRectangle {
        NotchedRectangle(
            corner: .topTrailing, notch: Self.searchNotch, cornerRadius: Self.cornerRadius, innerRadius: 24,
            outerRadius: 18)
    }

    private var pager: some View {
        HStack(spacing: 10) {
            arrow("chevron.left", label: "Previous", step: -1)
            HStack(spacing: 6) {
                ForEach(slides.indices, id: \.self) { position in
                    Capsule().fill(position == index % slides.count ? Glass.ink : Glass.ink.opacity(0.35))
                        .frame(width: position == index % slides.count ? 22 : 7, height: 7)
                        .onTapGesture { withAnimation(.easeInOut(duration: 0.5)) { index = position } }
                }
            }
            arrow("chevron.right", label: "Next", step: 1)
        }
        .padding(.horizontal, 8)
        .frame(height: 40)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay { Capsule().strokeBorder(Glass.rule) }
    }

    private func arrow(_ symbol: String, label: String, step: Int) -> some View {
        Button {
            self.step(step)
        } label: {
            Image(systemName: symbol).font(.system(size: 12, weight: .semibold)).frame(width: 26, height: 26)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func step(_ amount: Int) {
        withAnimation(.easeInOut(duration: 0.6)) {
            index = ((index + amount) % slides.count + slides.count) % slides.count
        }
    }
}

private struct HeroBackdrop<Art: View>: View {
    @ViewBuilder let art: Art

    var body: some View {
        art.frame(maxWidth: .infinity, maxHeight: .infinity)
        LinearGradient(
            stops: [
                .init(color: Glass.window.opacity(0.92), location: 0),
                .init(color: Glass.window.opacity(0.6), location: 0.38),
                .init(color: Glass.window.opacity(0), location: 0.7),
            ], startPoint: .leading, endPoint: .trailing)
    }
}

private struct HeroTags: View {
    let tags: [String]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(tags, id: \.self) { tag in
                Text(tag).font(.system(size: 12)).padding(.horizontal, 12).frame(height: 28)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay { Capsule().strokeBorder(Glass.rule) }
            }
        }
    }
}

private struct HeroEyebrow: View {
    let text: String

    var body: some View {
        Text(text.uppercased()).font(.system(size: 12, weight: .semibold)).tracking(1.2)
            .foregroundStyle(Glass.ink.opacity(0.75))
    }
}

private struct GameSlide: View {
    @Environment(AppModel.self) private var model
    let entry: LibraryEntry

    var body: some View {
        let activity = model.activity(of: entry.id)
        HeroBackdrop { CoverArt(entry: entry, kind: .hero, showsName: false) }
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                HeroEyebrow(text: eyebrow(activity.kind))
                StatusPill(kind: activity.kind, title: activity.title)
            }
            Text(entry.displayName).font(.system(size: 50, weight: .bold)).lineLimit(2).minimumScaleFactor(0.6)
            HeroTags(tags: [
                LibraryQuery.store(of: entry)?.title ?? "Added by hand", model.graphicsName(for: entry),
                model.runtimeName(for: entry),
            ])
            if let note = note(activity) {
                Text(note).foregroundStyle(Glass.ink.opacity(0.85)).lineLimit(3)
            }
            HeroActions(entry: entry, activity: activity)
        }
        .padding(36)
        .frame(maxWidth: 600, alignment: .leading)
    }

    private func eyebrow(_ kind: GameActivity.Kind) -> String {
        switch kind {
        case .running: "Playing now"
        case .bad: "Needs attention"
        case .busy: "Working on it"
        case .ready, .ended: "Jump back in"
        }
    }

    private func note(_ activity: GameActivity) -> String? {
        if let explanation = activity.explanation {
            return explanation
        }
        guard let run = entry.goodRun else {
            return nil
        }
        let date = run.endedAt.formatted(.dateTime.day().month(.abbreviated))
        return "Last good run: \(run.backend.displayName), \(run.minutes) min on \(date)."
    }
}

private struct PopularSlide: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    let game: PopularGame

    var body: some View {
        HeroBackdrop { StoreCover(name: game.title, steamAppID: game.appID, kind: .hero, showsName: false) }
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                HeroEyebrow(text: "Popular right now")
                Label("Not tried with Susi yet", systemImage: "exclamationmark.circle")
                    .font(.system(size: 12, weight: .semibold)).padding(.horizontal, 10).frame(height: 26)
                    .background(Glass.raised, in: Capsule())
            }
            Text(game.title).font(.system(size: 50, weight: .bold)).lineLimit(2).minimumScaleFactor(0.6)
            HeroTags(
                tags: [game.genre] + (game.isFree ? ["Free"] : []) + ["Steam"] + (game.isOnEpic ? ["Epic Games"] : []))
            Text(game.summary).foregroundStyle(Glass.ink.opacity(0.85)).lineLimit(3)
            HStack(spacing: 10) {
                Button {
                    if model.hasSteam {
                        model.openSteamStore(game.appID)
                    } else if let page = game.steamPage {
                        openURL(page)
                    }
                } label: {
                    HStack(spacing: 8) {
                        StoreMark(store: .steam, size: 18)
                        Text("Get on Steam")
                    }
                }
                .buttonStyle(GlassButtonStyle(isPrimary: true, height: 46))
                if let epic = game.epicSearch {
                    Button {
                        openURL(epic)
                    } label: {
                        HStack(spacing: 8) {
                            StoreMark(store: .epic, size: 18)
                            Text("Find on Epic")
                        }
                    }
                    .buttonStyle(GlassButtonStyle(height: 46))
                }
            }
            .padding(.top, 4)
        }
        .padding(36)
        .frame(maxWidth: 600, alignment: .leading)
    }
}

struct StatusPill: View {
    let kind: GameActivity.Kind
    let title: String

    var body: some View {
        HStack(spacing: 6) {
            StatusDot(kind: kind)
            Text(title).lineLimit(1)
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundStyle(Glass.colour(of: kind))
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(Glass.colour(of: kind).opacity(0.18), in: Capsule())
    }
}

private struct HeroActions: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry
    let activity: GameActivity

    var body: some View {
        HStack(spacing: 10) {
            if model.canTryAnotherSetup(entry.id) {
                Button {
                    model.tryAnotherSetup(for: entry.id)
                } label: {
                    Label("Try Another Setup", systemImage: GlassIcon.retry.symbol)
                }
                .buttonStyle(GlassButtonStyle(isPrimary: true, height: 46))
            }
            Button {
                GameActions(model: model, navigator: navigator).playOrStop(entry.id)
            } label: {
                Label(
                    activity == .running ? "Stop" : "Play",
                    systemImage: activity == .running ? "stop.fill" : "play.fill")
            }
            .buttonStyle(GlassButtonStyle(isPrimary: !model.canTryAnotherSetup(entry.id), height: 46))
            .disabled(activity.kind == .busy)
            Button("Game Details") { navigator.open(entry.id) }
                .buttonStyle(GlassButtonStyle(height: 46))
        }
        .padding(.top, 4)
    }
}
