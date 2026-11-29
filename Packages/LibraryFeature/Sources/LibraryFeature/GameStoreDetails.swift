import AppKit
import LaunchKit
import SwiftUI

struct RemoteImage: View {
    let address: URL?
    @State private var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().interpolation(.high).scaledToFill().allowsHitTesting(false)
            } else {
                Glass.raised
            }
        }
        .task(id: address) {
            guard let address else {
                return
            }
            image = await LoadedImages.image(for: address) { await StoreArtwork.download(address) }
        }
    }
}

struct SteamFacts: View {
    @Environment(AppModel.self) private var model
    let appID: Int?
    @State private var details: SteamGameDetails?

    var body: some View {
        Text(details.flatMap(Self.text) ?? " ").font(.system(size: 11, weight: .medium))
            .foregroundStyle(Glass.ink.opacity(0.7)).lineLimit(1)
            .task(id: appID) {
                if let appID {
                    details = await model.steamDetails(appID: appID)
                }
            }
    }

    static func text(_ details: SteamGameDetails) -> String? {
        let parts = [
            details.playtimeMinutes.map { GameStoreDetails.playtime($0) + " played" },
            details.achievementCount > 0 ? "\(details.achieved)/\(details.achievementCount) achievements" : nil,
        ].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

struct GameStoreDetails: View {
    @Environment(AppModel.self) private var model
    let entry: LibraryEntry
    @State private var details: SteamGameDetails?

    var body: some View {
        let facts = model.ownedSteamGames.first { $0.appID == entry.steamAppID }?.facts ?? SteamStoreFacts()
        VStack(alignment: .leading, spacing: 18) {
            Color.clear.frame(height: 0)
            let tiles = statTiles(facts)
            if !tiles.isEmpty {
                HStack(spacing: 12) {
                    ForEach(tiles, id: \.title) { $0 }
                }
            }
            if !facts.isEmpty || details?.summary != nil || (details?.achievementCount ?? 0) > 0 {
                HStack(alignment: .top, spacing: 18) {
                    AboutCard(facts: facts, summary: details?.summary).frame(maxWidth: .infinity, alignment: .top)
                    if let details, details.achievementCount > 0 {
                        AchievementsCard(details: details).frame(width: 420)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: entry.id) {
            if let appID = entry.steamAppID {
                details = await model.steamDetails(appID: appID)
            }
        }
    }

    private func statTiles(_ facts: SteamStoreFacts) -> [StatTile] {
        let day = Date.FormatStyle.dateTime.day().month(.abbreviated).year()
        return [
            details?.playtimeMinutes.map { StatTile(title: "Played", value: Self.playtime($0)) },
            details?.lastPlayed.map { StatTile(title: "Last played", value: $0.formatted(day)) },
            details.flatMap {
                $0.achievementCount > 0
                    ? StatTile(title: "Achievements", value: "\($0.achieved) of \($0.achievementCount)") : nil
            },
            facts.reviewSummary.map {
                StatTile(
                    title: "Steam reviews", value: $0, detail: facts.reviewPercentage.map { "\($0)% positive" })
            },
            facts.metacriticScore.map { StatTile(title: "Metacritic", value: "\($0)") },
            facts.releaseDate.map { StatTile(title: "Released", value: $0.formatted(day)) },
        ].compactMap { $0 }
    }

    static func playtime(_ minutes: Int) -> String {
        minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h"
    }
}

struct StatTile: View {
    let title: String
    let value: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased()).font(.system(size: 10.5, weight: .semibold)).tracking(0.8)
                .foregroundStyle(Glass.muted)
            Text(value).font(.system(size: 18, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
            if let detail {
                Text(detail).font(Glass.small).foregroundStyle(Glass.muted)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
        .glassSurface(cornerRadius: 16)
    }
}

private struct AboutCard: View {
    let facts: SteamStoreFacts
    let summary: String?

    var body: some View {
        GlassGroup(title: "About this game") {
            VStack(alignment: .leading, spacing: 14) {
                if let summary {
                    Text(summary).foregroundStyle(Glass.ink.opacity(0.85)).fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 8) {
                    line("Genre", facts.genres)
                    line("Developer", facts.developers)
                    line("Publisher", facts.publishers)
                    line("Series", facts.franchises)
                    line("Controller", facts.controllerSupport.map { [$0] } ?? [])
                    line("Languages", facts.languageCount > 0 ? ["\(facts.languageCount) languages"] : [])
                }
                if !facts.features.isEmpty {
                    FlowChips(items: facts.features)
                }
                Text("From Steam’s saved copy of your library on this Mac.").font(Glass.small)
                    .foregroundStyle(Glass.faint)
            }
        }
    }

    @ViewBuilder
    private func line(_ title: String, _ values: [String]) -> some View {
        if !values.isEmpty {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(title).foregroundStyle(Glass.muted).frame(width: 90, alignment: .leading)
                Text(values.joined(separator: ", "))
            }
        }
    }
}

private struct FlowChips: View {
    let items: [String]

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 140), spacing: 8, alignment: .leading)], alignment: .leading,
            spacing: 8
        ) {
            ForEach(items, id: \.self) { item in
                Text(item).font(.system(size: 12, weight: .medium)).lineLimit(1)
                    .padding(.horizontal, 12).frame(height: 28)
                    .background(Glass.raised, in: Capsule())
                    .overlay { Capsule().strokeBorder(Glass.rule) }
            }
        }
    }
}

private struct AchievementsCard: View {
    let details: SteamGameDetails

    var body: some View {
        GlassGroup(title: "Achievements") {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("\(details.achieved) of \(details.achievementCount) unlocked").font(Glass.bold)
                        Spacer()
                        Text(
                            details.achievementCount > 0 ? "\(details.achieved * 100 / details.achievementCount)%" : ""
                        )
                        .foregroundStyle(Glass.muted).monospacedDigit()
                    }
                    ProgressView(value: Double(details.achieved), total: Double(max(details.achievementCount, 1)))
                        .tint(Glass.colour(of: .running))
                }
                if !details.recentAchievements.isEmpty {
                    list("Recently unlocked", details.recentAchievements, isLocked: false)
                }
                if !details.nextAchievements.isEmpty {
                    list("Still to get", details.nextAchievements, isLocked: true)
                }
            }
        }
    }

    private func list(_ title: String, _ achievements: [SteamAchievement], isLocked: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased()).font(.system(size: 10.5, weight: .semibold)).tracking(0.8)
                .foregroundStyle(Glass.muted)
            ForEach(achievements.prefix(4)) { achievement in
                HStack(spacing: 12) {
                    RemoteImage(address: achievement.image).frame(width: 40, height: 40)
                        .saturation(isLocked ? 0 : 1).opacity(isLocked ? 0.6 : 1)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(achievement.name).font(Glass.bold).lineLimit(1)
                        Text(achievement.detail).font(Glass.small).foregroundStyle(Glass.muted).lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    if let percent = achievement.percentOfPlayers {
                        Text(percent.formatted(.number.precision(.fractionLength(1))) + "%")
                            .font(Glass.small).foregroundStyle(Glass.muted).monospacedDigit()
                            .help("Share of Steam players who have this achievement")
                    }
                }
            }
        }
    }
}
