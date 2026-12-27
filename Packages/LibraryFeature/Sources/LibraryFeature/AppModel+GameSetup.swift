import CoreModels
import Foundation
import LaunchKit

extension AppModel {
    func availableBackends(for runner: LibraryEntry) -> Set<GraphicsBackend> {
        let healthy = runtimeStatuses.first { status in
            if case .healthy = status.health { true } else { false }
        }
        guard let installation = runner.runtimeInstallation ?? settings.preferredRuntime ?? healthy?.installation else {
            return [.wined3d]
        }
        return makeRuntime(installation).supportedGraphicsBackends
    }

    func advice(for program: URL, runningIn runner: LibraryEntry) async -> SetupAdvice {
        let available = availableBackends(for: runner)
        return await Task.detached {
            GameSetupAdvisor.advice(for: GameInspector.inspect(program), available: available)
        }.value
    }

    func chromiumBackend(for entry: LibraryEntry) async -> GraphicsBackend? {
        await isChromiumApp(entry) && availableBackends(for: entry).contains(.dxmt) ? .dxmt : nil
    }

    private func isChromiumApp(_ entry: LibraryEntry) async -> Bool {
        guard entry.kind == .app else {
            return false
        }
        let executable = entry.executable
        return await Task.detached { ChromiumApp.isChromiumApp(executable) }.value
    }

    func launchArguments(for entry: LibraryEntry) async -> [String] {
        if await isChromiumApp(entry) {
            return ChromiumApp.launchArguments(entry.arguments, backend: backendInUse(by: entry))
        }
        let executable = entry.executable
        let engine = await Task.detached { GameInspector.engine(of: executable) }.value
        return GameSetupAdvisor.launchArguments(entry.arguments, engine: engine, backend: backendInUse(by: entry))
    }

    func adviseSteam(about games: [SteamGame]) async {
        guard let steam = entries.first(where: { $0.id == SteamClient.gameID }) else {
            return
        }
        var advice: [String: SetupAdvice] = [:]
        for game in games {
            let program = game.installFolder.appending(path: game.programRelativePath)
            if let profile = catalogue.profile(matchingSteamAppID: game.appID) {
                advice.merge(SteamGameEntries.settings(from: profile, program: program.lastPathComponent)) { own, _ in
                    own
                }
            } else {
                advice[program.lastPathComponent] = await self.advice(for: program, runningIn: steam)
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
