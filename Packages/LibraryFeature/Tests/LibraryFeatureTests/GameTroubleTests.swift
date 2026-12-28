import CoreModels
import Foundation
import LaunchKit
import Testing

@testable import LibraryFeature

@MainActor
struct GameTroubleTests {
    private let model: AppModel
    private let game: GameID

    init() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        model = AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
                userName: "testuser"))
        await model.load()
        game = try #require(
            await model.addGame(executable: URL(filePath: "/Games/Example/Game.exe"), displayName: "Example")
        ).id
    }

    @Test(arguments: [
        (Duration.seconds(130), "Crashed after 2 minutes"), (.seconds(20), "Crashed after 20 seconds"),
        (.seconds(3900), "Crashed after 1 hour, 5 minutes"),
    ])
    func saysHowLongACrashedGameRan(played: Duration, title: String) {
        model.activities[game] = .finished(.programCrashed)
        model.playedFor[game] = played
        #expect(model.trouble(of: game)?.title == title)
    }

    @Test func leavesHealthyGamesAlone() {
        for activity in [GameActivity.running, .closed, .finished(.exited(code: 0)), .finished(.stoppedByUser)] {
            model.activities[game] = activity
            #expect(model.trouble(of: game) == nil)
        }
    }

    @Test func explainsAFrozenGameAndOneThatCouldNotStart() {
        model.activities[game] = .running
        model.frozenGames.insert(game)
        #expect(model.trouble(of: game)?.title == "Not responding")
        model.activities[game] = .failed(message: "No Wine.", suggestions: ["Get Wine."])
        #expect(model.trouble(of: game) == GameTrouble(title: "Could not start", advice: "No Wine. Get Wine."))
    }

    @Test func offersHelpWhenAGameClosesVerySoon() {
        model.activities[game] = .closed
        model.playedFor[game] = .seconds(40)
        #expect(model.trouble(of: game)?.kind == .ended)
        #expect(model.canTryAnotherSetup(game))
        model.playedFor[game] = GameTrouble.earlyCloseLimit
        #expect(model.trouble(of: game) == nil)
        #expect(!model.canTryAnotherSetup(game))
    }

    @Test func listsWhichSetupsWereTried() {
        let trials = SetupTrial.list(ranked: [.dxmt, .d3dmetal, .wined3d], failed: [.dxmt], current: .d3dmetal)
        #expect(trials.map(\.state) == [.failed, .current, .next])
        let unranked = SetupTrial.list(ranked: [.dxmt, .wined3d], failed: [], current: .d3dmetal)
        #expect(unranked.map(\.backend) == [.d3dmetal, .dxmt, .wined3d])
        #expect(unranked.map(\.state) == [.current, .next, .untried])
    }
}
