import CoreModels
import Foundation
import LaunchKit
import RuntimeKit

extension AppModel {
    public var hasSteam: Bool {
        entries.contains { $0.id == SteamClient.gameID }
    }

    public var hasRockstarLauncher: Bool {
        entries.contains { $0.id == RockstarLauncher.gameID }
    }

    public var hasEpicGamesLauncher: Bool {
        entries.contains { $0.id == EpicGamesLauncher.gameID }
    }

    public func setUpSteam() {
        setUp(SteamClient.setup)
    }

    public func setUpRockstarLauncher() {
        setUp(RockstarLauncher.setup)
    }

    public func setUpEpicGamesLauncher() {
        setUp(EpicGamesLauncher.setup)
    }

    private func setUp(_ client: ClientSetup) {
        guard installProgress == nil, !entries.contains(where: { $0.id == client.gameID }) else {
            return
        }
        installProgress = InstallProgress(gameID: client.gameID, displayName: client.displayName, stage: .downloading)
        Task { await runSetup(of: client) }
    }

    private func runSetup(of client: ClientSetup) async {
        let downloader = InstallerDownloader(folder: environment.downloadsFolder, allowedHosts: client.installerHosts)
        await refreshRuntimes()
        let runtime = client.prefersCrossOverRuntime ? crossOverRuntime : nil
        do {
            let installer = try await downloader.download(client.installerAddress)
            await runInstall(
                installer.file, for: client.gameID, arguments: client.silentInstall,
                expecting: client.clientRelativePath, on: runtime)
        } catch {
            installProgress?.stage = .failed(message: (error as? any UserFacingError)?.userMessage ?? "\(error)")
            return
        }
        if entries.contains(where: { $0.id == client.gameID }) {
            updateGraphics(of: client.gameID, backend: client.graphicsBackend, programBackends: client.programBackends)
            updateComponents(of: client.gameID, to: client.components)
            if let runtime {
                updateRuntime(of: client.gameID, to: runtime)
            }
        }
    }

    private var crossOverRuntime: URL? {
        runtimeStatuses.first { status in
            guard case .healthy = status.health else {
                return false
            }
            return makeRuntime(status.installation).isCrossOverBased
        }?.installation
    }

    static let steamUpdateGaveUp =
        "Steam's first update keeps stopping. Check your internet connection, then press Play to try again."

    func watchSteamUpdate(of entry: LibraryEntry) {
        let log = entry.gameFolder.appending(path: SteamUpdateWatchdog.logRelativePath)
        steamUpdateWatch?.cancel()
        steamUpdateWatch = Task {
            var watchdog = SteamUpdateWatchdog(startedAt: .now)
            while activity(of: entry.id) == .running {
                try? await Task.sleep(for: SteamUpdateWatchdog.checkInterval)
                guard !Task.isCancelled else {
                    return
                }
                let text = (try? String(contentsOf: log, encoding: .utf8)) ?? ""
                switch watchdog.check(log: text, at: .now) {
                case .keepWaiting:
                    continue
                case .finished:
                    steamUpdateRestarts = 0
                    return
                case .stalled where isAnySteamGameActive:
                    return
                case .stalled:
                    await restartStalledSteam(entry.id)
                    return
                }
            }
        }
    }

    private var isAnySteamGameActive: Bool {
        entries.contains { $0.steamAppID != nil && activity(of: $0.id).isActive }
    }

    private func restartStalledSteam(_ game: GameID) async {
        guard steamUpdateRestarts < SteamUpdateWatchdog.restartLimit else {
            steamUpdateRestarts = 0
            problem = Self.steamUpdateGaveUp
            return
        }
        steamUpdateRestarts += 1
        activities[game] = .stopping
        do {
            if let supervisor = runningSupervisors[game] {
                _ = try await supervisor.stop(game)
            } else {
                try await steamController().terminateEverything()
            }
        } catch {
            report(error)
            return
        }
        await waitUntilIdle(game)
        play(game)
    }
}
