import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import Testing

@testable import LibraryFeature

@MainActor
struct ProblemReportTests {
    private func makeReport(
        title: String = "Example: Crashed", facts: [String] = ["Game: Example"], log: [String] = []
    ) throws -> ProblemReport {
        let redactor = try Redactor(
            homeDirectory: URL(filePath: "/Users/testuser"), userName: "testuser", environment: [:])
        return ProblemReport(title: title, facts: facts, logLines: log, redactor: redactor)
    }

    private func query(_ address: URL?) throws -> [String: String] {
        let address = try #require(address)
        let items = try #require(URLComponents(url: address, resolvingAgainstBaseURL: false)?.queryItems)
        return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
    }

    @Test func opensAFilledInGitHubForm() throws {
        let address = try makeReport(log: ["err: broken"]).address(moment: .playing, note: "C++ & more #1")
        let query = try query(address)
        #expect(address?.host() == "github.com")
        #expect(address?.path() == "/buricodes/susi/issues/new")
        #expect(query["template"] == "bug_report.md")
        #expect(query["title"] == "Example: Crashed")
        #expect(query["body"]?.contains("When: Playing\n\nC++ & more #1") == true)
        #expect(query["body"]?.contains("err: broken") == true)
        #expect(address?.absoluteString.contains("+") == false)
    }

    @Test func removesPrivateDetailsEverywhere() throws {
        let secret = "testuser at /Users/testuser/Games, me@example.com, 76561198000000000, token=abcdef123456"
        let report = try makeReport(title: secret, facts: [secret], log: [secret])
        let query = try query(report.address(moment: .starting, note: secret))
        for text in [query["title"], query["body"], report.addedText].compactMap({ $0 }) {
            for value in ["testuser", "me@example.com", "76561198000000000", "abcdef123456"] {
                #expect(!text.contains(value))
            }
        }
    }

    @Test func keepsHostileTextInsideTheForm() throws {
        let hostile = "``` &title=Other&labels=x @someone\n# Heading"
        let query = try query(makeReport(facts: [hostile], log: [hostile]).address(moment: .frozen, note: "&a=b"))
        #expect(Set(query.keys) == ["template", "title", "body"])
        #expect(query["title"] == "Example: Crashed")
        #expect(query["body"]?.components(separatedBy: "```").count == 3)
    }

    @Test(arguments: ["a", "👨‍👩‍👧‍👦", "%&#"])
    func alwaysFitsInAnAddress(piece: String) throws {
        let long = String(repeating: piece, count: 5_000)
        let lines = (0..<25).map { "err: \($0) " + String(repeating: "x&", count: 95) }
        let address = try #require(try makeReport(title: long, log: lines).address(moment: .menus, note: long))
        #expect(address.absoluteString.count <= ProblemReport.maximumAddressLength)
    }

    @Test func keepsTheNewestLogLinesWhenThereIsNoRoom() throws {
        let lines = (0..<25).map { "err: line \($0) " + String(repeating: "&", count: 180) }
        let body = try query(makeReport(log: lines).address(moment: .menus, note: ""))["body"]
        #expect(body?.contains("line 24 ") == true)
        #expect(body?.contains("line 0 ") == false)
    }

    @Test func describesTheLastLaunch() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        let home = root.appending(path: "Home")
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: home, userName: "testuser"))
        await model.load()
        let entry = try #require(
            await model.addGame(executable: home.appending(path: "Games/Game.exe"), displayName: "Example"))
        let logs = try LaunchLogDirectory.create(in: model.environment.logsFolder, for: entry.id, at: Date())
        try Data("fixme: quiet\nwine: Unhandled page fault in \(home.path)/Games\n".utf8).write(to: logs.standardError)
        await model.finish(entry.id, outcome: .programCrashed, logs: logs.url)
        model.playedFor[entry.id] = .seconds(130)
        let report = try await model.problemReport(for: entry.id)
        #expect(report.title == "Example: Crashed after 2 minutes")
        #expect(report.logLines == ["wine: Unhandled page fault in ~/Games"])
        #expect(report.facts.contains("Game: Example (Added by hand)"))
        #expect(report.facts.contains { $0.hasPrefix("Found: ") })
        #expect(model.likelyMoment(of: entry.id) == .playing)
    }

    @Test func reportsAProblemWithoutAGame() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
                userName: "testuser"))
        let report = try await model.problemReport(for: nil)
        let body = try query(report.address(moment: nil, note: "The window is empty"))["body"]
        #expect(report.title == "Problem with Susi")
        #expect(report.suggestedQuestion.isEmpty)
        #expect(report.facts.map { $0.prefix { $0 != ":" } } == ["Susi", "Mac", "Wine"])
        #expect(body?.contains("## What happened\n\nThe window is empty") == true)
        #expect(!report.prompt(question: "How do I add a game?").contains("log"))
    }
}
