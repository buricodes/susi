import CoreModels
import Foundation
import LaunchKit

extension AppModel {
    var availableBackends: Set<GraphicsBackend> {
        hasD3DMetal ? [.wined3d, .dxmt, .d3dmetal] : [.wined3d, .dxmt]
    }

    func advice(for program: URL) async -> SetupAdvice {
        let available = availableBackends
        return await Task.detached {
            GameSetupAdvisor.advice(for: GameInspector.inspect(program), available: available)
        }.value
    }

    func launchArguments(for entry: LibraryEntry) async -> [String] {
        let executable = entry.executable
        let engine = await Task.detached { GameInspector.engine(of: executable) }.value
        return GameSetupAdvisor.launchArguments(entry.arguments, engine: engine, backend: backendInUse(by: entry))
    }

    func adviseSteam(about games: [SteamGame]) async {
        var advice: [String: SetupAdvice] = [:]
        for game in games {
            let program = game.installFolder.appending(path: game.programRelativePath)
            if let profile = catalogue.profile(matchingSteamAppID: game.appID) {
                advice.merge(SteamGameEntries.settings(from: profile, program: program.lastPathComponent)) { own, _ in
                    own
                }
            } else {
                advice[program.lastPathComponent] = await self.advice(for: program)
            }
        }
        guard let index = entries.firstIndex(where: { $0.id == SteamClient.gameID }) else {
            return
        }
        let advised = SteamGameEntries.advised(entries[index], with: advice)
        guard advised != entries[index] else {
            return
        }
        entries[index] = advised
        saveLibrary()
    }
}
