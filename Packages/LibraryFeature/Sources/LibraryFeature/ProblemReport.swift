import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit

struct ProblemReport: Sendable {
    enum Moment: String, CaseIterable, Sendable {
        case starting = "Starting"
        case menus = "In the menus"
        case playing = "Playing"
        case frozen = "It froze"
    }

    static let newIssue = "https://github.com/buricodes/susi/issues/new"
    static let template = "bug_report.md"
    static let maximumAddressLength = 7_500
    static let maximumNoteLength = 500
    static let noteLengths = [200, 50, 0]
    static let maximumTitleLength = 120

    let isAboutGame: Bool
    let title: String
    let facts: [String]
    let logLines: [String]
    let redactor: any Redacting

    init(
        isAboutGame: Bool = true, title: String, facts: [String], logLines: [String], redactor: any Redacting
    ) {
        self.isAboutGame = isAboutGame
        self.title = Self.shortened(redactor.redact(title), to: Self.maximumTitleLength)
        self.facts = facts.map(redactor.redact)
        self.logLines = logLines.map(redactor.redact)
        self.redactor = redactor
    }

    var addedText: String {
        Self.addedText(facts: facts, logLines: logLines)
    }

    func address(moment: Moment?, note: String) -> URL? {
        fitted(redactor.redact(note), within: Self.maximumAddressLength) { note, logLines in
            Contact.filled(
                Self.newIssue,
                [
                    URLQueryItem(name: "template", value: Self.template), URLQueryItem(name: "title", value: title),
                    URLQueryItem(name: "body", value: body(moment: moment, note: note, logLines: logLines)),
                ])
        }
    }

    func emailAddress(moment: Moment?, note: String) -> URL? {
        fitted(redactor.redact(note), within: Self.maximumAddressLength) { note, logLines in
            Contact.address(subject: title, body: body(moment: moment, note: note, logLines: logLines))
        }
    }

    func fitted(_ ownWords: String, within limit: Int, address: (String, [String]) -> URL?) -> URL? {
        let withoutLog = Self.noteLengths.map { (note: $0, log: logLines.count) }
        let choices = (0...logLines.count).map { (note: Self.maximumNoteLength, log: $0) } + withoutLog
        for choice in choices {
            let url = address(Self.shortened(ownWords, to: choice.note), Array(logLines.dropFirst(choice.log)))
            if let url, url.absoluteString.count <= limit {
                return url
            }
        }
        return nil
    }

    static func fenced(_ text: String) -> String {
        "```text\n\(text.replacing("```", with: "'''"))\n```"
    }

    private func body(moment: Moment?, note: String, logLines: [String]) -> String {
        """
        ## What happened

        \(moment.map { "When: \($0.rawValue)\n\n" } ?? "")\(note)

        ## Added by Susi

        \(Self.fenced(Self.addedText(facts: facts, logLines: logLines)))
        """
    }

    private static func shortened(_ text: String, to length: Int) -> String {
        String(text.unicodeScalars.prefix(length))
    }

    static func addedText(facts: [String], logLines: [String]) -> String {
        (facts + (logLines.isEmpty ? [] : ["", "Log:"] + logLines)).joined(separator: "\n")
    }
}

extension AppModel {
    func logs(of game: GameID) -> URL? {
        if let own = lastLaunches[game]?.logs {
            return own
        }
        if entries.first(where: { $0.id == game })?.steamAppID != nil {
            return lastLaunches[SteamClient.gameID]?.logs
        }
        return epicGames.contains { $0.gameID == game } ? lastLaunches[EpicGamesLauncher.gameID]?.logs : nil
    }

    func problemReport(for game: GameID?) async throws -> ProblemReport {
        guard let game else {
            return ProblemReport(
                isAboutGame: false, title: "Problem with Susi",
                facts: computerFacts(runtime: defaultRuntimeName), logLines: [], redactor: try makeRedactor())
        }
        let entry = entries.first { $0.id == game }
        let name = entry?.displayName ?? epicGames.first { $0.gameID == game }?.title ?? game.rawValue
        let happened = trouble(of: game)?.title ?? statusTitle(of: game)
        let errorLog = logs(of: game).map { LaunchLogDirectory(url: $0).standardError }
        let logLines = await Task.detached { errorLog.map(LogClassifier.problemLines(inLogAt:)) ?? [] }.value
        return ProblemReport(
            title: "\(name): \(happened)", facts: facts(about: game, named: name, happened: happened),
            logLines: logLines, redactor: try makeRedactor())
    }

    func likelyMoment(of game: GameID) -> ProblemReport.Moment {
        if isNotResponding(game) {
            return .frozen
        }
        return (playedFor[game] ?? .zero) < .seconds(60) ? .starting : .playing
    }

    private func facts(about game: GameID, named name: String, happened: String) -> [String] {
        let entry = entries.first { $0.id == game }
        let runtime = entry?.runtimeInstallation.map(RuntimeNaming.displayName(for:)) ?? defaultRuntimeName
        let store = entry == nil ? "Epic Games" : entry?.steamAppID.map { "Steam, app \($0)" } ?? "Added by hand"
        let tried = (entry?.failedBackends ?? []).map(\.displayName).joined(separator: ", ")
        return [
            "Game: \(name) (\(store))",
            "Result: \(happened)",
        ] + computerFacts(runtime: runtime)
            + [
                entry.map { "Graphics: \(backendInUse(by: $0).displayName)" },
                tried.isEmpty ? nil : "Graphics that did not work: \(tried)",
            ].compactMap { $0 } + (lastLaunches[game]?.findings ?? []).map { "Found: \($0.summary)" }
    }

    private func computerFacts(runtime: String?) -> [String] {
        [
            "Susi: \(currentVersion ?? Self.developmentVersion)",
            "Mac: \(host.macModel), \(host.chip), macOS \(host.macOSVersion)",
            "Wine: \(runtime ?? "none working")",
        ]
    }
}
