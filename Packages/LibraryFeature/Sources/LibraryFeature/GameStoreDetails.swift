import AppKit
import LaunchKit
import SwiftUI

struct RemoteImage: View {
    let address: URL?
    @State private var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().interpolation(.high).scaledToFill()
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

struct GameStoreDetails: View {
    @Environment(AppModel.self) private var model
    let entry: LibraryEntry
    @State private var details: SteamGameDetails?

    var body: some View {
        Group {
            if let details {
                HStack(alignment: .top, spacing: 18) {
                    about(details).frame(maxWidth: .infinity, alignment: .topLeading)
                    if details.achievementCount > 0 {
                        AchievementsCard(details: details).frame(width: 420)
                    }
                }
            }
        }
        .task(id: entry.id) { details = await model.steamDetails(for: entry) }
    }

    private func about(_ details: SteamGameDetails) -> some View {
        GlassGroup(title: "About this game") {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    if let minutes = details.playtimeMinutes {
                        fact("Played", Self.playtime(minutes))
                    }
                    if let lastPlayed = details.lastPlayed {
                        fact("Last played", lastPlayed.formatted(.dateTime.day().month(.abbreviated).year()))
                    }
                    if details.achievementCount > 0 {
                        fact("Achievements", "\(details.achieved) of \(details.achievementCount)")
                    }
                }
                if let summary = details.summary {
                    Text(summary).foregroundStyle(Glass.ink.opacity(0.85)).fixedSize(horizontal: false, vertical: true)
                }
                if !details.developers.isEmpty {
                    line("Developer", details.developers)
                }
                if !details.publishers.isEmpty {
                    line("Publisher", details.publishers)
                }
                Text("From Steam’s saved copy of your library on this Mac.").font(Glass.small)
                    .foregroundStyle(Glass.faint)
            }
        }
    }

    private func fact(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased()).font(.system(size: 10.5, weight: .semibold)).tracking(0.8)
                .foregroundStyle(Glass.muted)
            Text(value).font(.system(size: 17, weight: .semibold))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassInset(fill: Glass.field, cornerRadius: 14)
    }

    private func line(_ title: String, _ names: [String]) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title).foregroundStyle(Glass.muted).frame(width: 80, alignment: .leading)
            Text(names.joined(separator: ", "))
        }
    }

    static func playtime(_ minutes: Int) -> String {
        minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h \(minutes % 60) min"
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
