import CoreModels
import LaunchKit
import SwiftUI

struct StoreItemDetails: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let item: LibraryItem
    let store: LibraryStore
    @State private var details: SteamStoreDetails?
    @State private var antiCheat: SteamAntiCheat?
    @State private var freeSpace: Int64?

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 28) {
                if let antiCheat {
                    AntiCheatNotice(
                        antiCheat: antiCheat, storage: details?.minimum?.storage, isInstalled: item.isInstalled)
                }
                StatStrip(stats: details.map { Self.stats(of: $0, freeSpace: freeSpace) } ?? basicStats)
            }
            .tourTarget(.check)
            if let details {
                HStack(alignment: .top, spacing: 40) {
                    if let minimum = details.minimum {
                        RequirementsTable(minimum: minimum, recommended: details.recommended).layoutPriority(1)
                    }
                    StoreFacts(details: details).frame(
                        minWidth: 230, maxWidth: details.minimum == nil ? .infinity : 340)
                }
            }
            footer
        }
        .task(id: item.id) { await load() }
    }

    private var footer: some View {
        HStack(spacing: 16) {
            Text(
                (details == nil ? "" : "Details from Steam’s store page. ")
                    + "\(store.title) installs and starts this game."
            )
            .foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button("\(store.title) Settings") { navigator.open(store.launcher) }
                .buttonStyle(GlassButtonStyle(height: 34))
        }
    }

    private var basicStats: [Stat] {
        let status = GameActions(model: model, navigator: navigator).status(of: item)
        var stats = [Stat(title: "Store", value: store.title), Stat(title: "Status", value: status.title)]
        if case .epic(let game) = item, let developer = game.developer {
            stats.append(Stat(title: "Made by", value: developer))
        }
        return stats
    }

    private func load() async {
        freeSpace = model.freeSpace()
        guard let appID = item.storePageAppID else {
            return
        }
        let page = await model.storePage(appID: appID)
        withAnimation(.easeOut(duration: 0.25)) { details = page?.details }
        let found = await model.kernelAntiCheat(appID: appID)
        withAnimation(.easeOut(duration: 0.25)) { antiCheat = found }
    }

    static func stats(of details: SteamStoreDetails, freeSpace: Int64?) -> [Stat] {
        [
            (details.minimum?.storage ?? details.recommended?.storage).map {
                Stat(
                    title: "Storage", value: $0,
                    detail: freeSpace.map { "\($0 / 1_000_000_000) GB free" })
            },
            details.releaseDate.map { Stat(title: "Released", value: $0) },
            players(of: details),
            details.controller.map {
                Stat(
                    title: "Controller", value: $0 == .full ? "Full support" : "Partial support",
                    detail: details.takesPlayStationControllers ? "PlayStation controllers too" : nil)
            },
            details.ageRating.map { Stat(title: "Age rating", value: "\($0)", detail: details.contentNotes) },
        ].compactMap { $0 }
    }

    private static func players(of details: SteamStoreDetails) -> Stat? {
        let extras = [
            details.hasCoOp ? "Co-op" : nil,
            details.isAcrossPlatforms ? (details.hasCoOp ? "across platforms" : "Across platforms") : nil,
        ]
        .compactMap { $0 }
        let detail = extras.isEmpty ? nil : extras.joined(separator: ", ")
        return switch (details.isPlayedAlone, details.isPlayedOnline) {
        case (true, true): Stat(title: "Players", value: "Solo and online", detail: detail)
        case (true, false): Stat(title: "Players", value: "Solo", detail: detail)
        case (false, true): Stat(title: "Players", value: "Online", detail: detail)
        case (false, false): nil
        }
    }
}

struct AntiCheatNotice: View {
    let antiCheat: SteamAntiCheat
    let storage: String?
    let isInstalled: Bool

    var body: some View {
        GlassNotice(tone: antiCheat.needsSecureBoot ? .error : .warning) {
            Text(title).font(Glass.bold)
            Text(explanation).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    var title: String {
        antiCheat.needsSecureBoot ? "Not expected to work on a Mac" : "Some or all of this game may not work on a Mac"
    }

    var explanation: String {
        let cause = "It uses \(antiCheat.name), an anti cheat that runs deep inside Windows"
        let effect =
            antiCheat.needsSecureBoot ? " and also needs Secure Boot." : ". Online play is the most likely to fail."
        guard !isInstalled else {
            return cause + effect
        }
        return cause + effect + " Check before downloading\(storage.map { " \($0)" } ?? "")."
    }
}

private struct RequirementsTable: View {
    let minimum: SteamRequirements
    let recommended: SteamRequirements?

    var body: some View {
        GlassGroup(title: "What it needs") {
            Grid(alignment: .topLeading, horizontalSpacing: 20, verticalSpacing: 10) {
                GridRow {
                    Color.clear.frame(width: 0, height: 0)
                    heading("To run it")
                    if recommended != nil {
                        heading("To run it well")
                    }
                }
                row("Memory", \.memory)
                row("Graphics card", \.graphics)
                row("Processor", \.processor)
                row("Windows", \.system)
                row("Storage", \.storage)
            }
            Text("Written by the game’s makers for Windows PCs. A Mac running it through Susi needs more.")
                .font(Glass.small).foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func heading(_ title: String) -> some View {
        Text(title).font(.system(size: 12)).foregroundStyle(Glass.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func row(_ title: String, _ value: KeyPath<SteamRequirements, String?>) -> some View {
        if minimum[keyPath: value] != nil || recommended?[keyPath: value] != nil {
            GlassDivider()
            GridRow {
                Text(title).foregroundStyle(Glass.muted).fixedSize()
                cell(minimum[keyPath: value])
                if let recommended {
                    cell(recommended[keyPath: value])
                }
            }
        }
    }

    private func cell(_ value: String?) -> some View {
        Text(value ?? "Not given").foregroundStyle(value == nil ? Glass.muted : Glass.ink)
            .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct StoreFacts: View {
    let details: SteamStoreDetails

    var body: some View {
        GlassGroup(title: "About this game") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                    if index > 0 {
                        GlassDivider()
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(line.title).foregroundStyle(Glass.muted).frame(width: 90, alignment: .leading)
                        Text(line.value).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private var lines: [(title: String, value: String)] {
        [
            ("Made by", Self.shortList(details.developers)),
            ("Published by", Self.shortList(details.publishers)),
            ("Languages", languages),
            ("Extra account", details.extraAccount),
        ].compactMap { title, value in value.map { (title, $0) } }
    }

    private var languages: String? {
        guard details.languageCount > 0 else {
            return nil
        }
        return details.spokenLanguageCount > 0
            ? "\(details.languageCount), \(details.spokenLanguageCount) with full audio" : "\(details.languageCount)"
    }

    private static func shortList(_ names: [String]) -> String? {
        guard names.count > 2 else {
            return names.isEmpty ? nil : names.formatted(.list(type: .and).locale(Locale(identifier: "en_GB")))
        }
        return "\(names[0]), \(names[1]) and \(names.count - 2) more"
    }
}
