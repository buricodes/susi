import CoreModels
import SwiftUI

struct LibraryHero: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry
    let recent: [LibraryEntry]
    @Binding var picked: GameID?

    var body: some View {
        let activity = model.activity(of: entry.id)
        ZStack(alignment: .bottomLeading) {
            CoverArt(entry: entry, kind: .hero, showsName: false)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            LinearGradient(
                stops: [
                    .init(color: Glass.window.opacity(0.92), location: 0),
                    .init(color: Glass.window.opacity(0.6), location: 0.38),
                    .init(color: Glass.window.opacity(0), location: 0.68),
                ], startPoint: .leading, endPoint: .trailing)
            details(activity).padding(36).frame(maxWidth: 560, alignment: .leading)
        }
        .overlay(alignment: .trailing) {
            if recent.count > 1 {
                recentList.padding(18)
            }
        }
        .frame(height: 360)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Glass.rule) }
        .shadow(color: .black.opacity(0.45), radius: 30, y: 16)
    }

    private func details(_ activity: GameActivity) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Text(eyebrow(activity.kind).uppercased()).font(.system(size: 12, weight: .semibold)).tracking(1.2)
                    .foregroundStyle(Glass.ink.opacity(0.75))
                StatusPill(kind: activity.kind, title: activity.title)
            }
            Text(entry.displayName).font(.system(size: 50, weight: .bold)).lineLimit(2).minimumScaleFactor(0.6)
            HStack(spacing: 8) {
                ForEach(tags, id: \.self) { tag in
                    Text(tag).font(.system(size: 12)).padding(.horizontal, 12).frame(height: 28)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay { Capsule().strokeBorder(Glass.rule) }
                }
            }
            if let note = note(activity) {
                Text(note).foregroundStyle(Glass.ink.opacity(0.85)).lineLimit(3)
            }
            HeroActions(entry: entry, activity: activity)
        }
    }

    private var recentList: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Recently played").font(.system(size: 12, weight: .semibold)).foregroundStyle(Glass.muted)
                .padding(.horizontal, 6)
            ForEach(recent) { item in
                let activity = model.activity(of: item.id)
                Button {
                    picked = item.id
                } label: {
                    HStack(spacing: 12) {
                        CoverArt(entry: item, showsName: false, iconSize: 24).frame(width: 44, height: 60)
                            .glassOutline(cornerRadius: 9)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.displayName).font(Glass.bold).lineLimit(1)
                            Text(activity.title).font(.system(size: 12)).foregroundStyle(
                                Glass.colour(of: activity.kind)
                            )
                            .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(8)
                    .background(item.id == entry.id ? Glass.selected : .clear, in: RoundedRectangle(cornerRadius: 14))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(item.id == entry.id ? .isSelected : [])
            }
        }
        .padding(12)
        .frame(width: 260)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Glass.window.opacity(0.35), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .glassSurface()
    }

    private var tags: [String] {
        [
            LibraryQuery.isSteam(entry) ? "Steam" : "Other", model.graphicsName(for: entry),
            model.runtimeName(for: entry),
        ]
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
