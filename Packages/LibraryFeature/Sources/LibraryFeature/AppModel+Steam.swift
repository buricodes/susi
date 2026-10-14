import CoreModels
import Foundation
import LaunchKit
import RuntimeKit

extension AppModel {
    public var hasSteam: Bool {
        entries.contains { $0.id == SteamClient.gameID }
    }

    public func setUpSteam() {
        guard installProgress == nil, !hasSteam else {
            return
        }
        installProgress = InstallProgress(
            gameID: SteamClient.gameID, displayName: SteamClient.displayName, stage: .downloading)
        Task { await runSteamSetup() }
    }

    private func runSteamSetup() async {
        let downloader = InstallerDownloader(
            folder: environment.downloadsFolder, allowedHosts: SteamClient.installerHosts)
        do {
            let installer = try await downloader.download(SteamClient.installerAddress)
            await runInstall(
                installer.file, for: SteamClient.gameID, arguments: SteamClient.silentInstall,
                expecting: SteamClient.clientRelativePath)
        } catch {
            installProgress?.stage = .failed(message: (error as? any UserFacingError)?.userMessage ?? "\(error)")
            return
        }
        if hasSteam {
            updateGraphics(
                of: SteamClient.gameID, backend: SteamClient.graphicsBackend,
                programBackends: SteamClient.programBackends)
        }
    }

    static let steamUpdateGaveUp =
        "Steam's first update keeps stopping. Check your internet connection, then press Play to try again."

    func watchSteamUpdate(of entry: LibraryEntry) {
        let log = entry.gameFolder.appending(path: SteamUpdateWatchdog.logRelativePath)
        Task {
            var watchdog = SteamUpdateWatchdog(startedAt: .now)
            while activity(of: entry.id) == .running {
                try? await Task.sleep(for: SteamUpdateWatchdog.checkInterval)
                let text = (try? String(contentsOf: log, encoding: .utf8)) ?? ""
                switch watchdog.check(log: text, at: .now) {
                case .keepWaiting:
                    continue
                case .finished:
                    steamUpdateRestarts = 0
                    return
                case .stalled:
                    await restartStalledSteam(entry.id)
                    return
                }
            }
        }
    }

    private func restartStalledSteam(_ game: GameID) async {
        guard steamUpdateRestarts < SteamUpdateWatchdog.restartLimit, let supervisor = runningSupervisors[game] else {
            steamUpdateRestarts = 0
            problem = Self.steamUpdateGaveUp
            return
        }
        steamUpdateRestarts += 1
        activities[game] = .stopping
        do {
            _ = try await supervisor.stop(game)
        } catch {
            report(error)
            return
        }
        while activity(of: game).isActive {
            try? await Task.sleep(for: .milliseconds(200))
        }
        play(game)
    }
}
