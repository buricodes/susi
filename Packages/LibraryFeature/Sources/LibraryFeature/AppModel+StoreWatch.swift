import CoreModels
import Foundation
import LaunchKit

extension AppModel {
    static let storeWatchInterval = Duration.seconds(3)

    func watchStores() async {
        var loads: [LibraryStore: BackgroundLoad] = [:]
        var watchdogs: [GameID: FreezeWatchdog] = [:]
        var wasSteamRunning = true
        while !Task.isCancelled {
            if let steam = await processes(of: .steam) {
                followSteam(steam)
                markBusy(.steam, steam, load: &loads[.steam, default: BackgroundLoad()])
            } else {
                busyStores.remove(.steam)
            }
            if let epic = await processes(of: .epic) {
                followEpic(epic, watchdogs: &watchdogs)
                markBusy(.epic, epic, load: &loads[.epic, default: BackgroundLoad()])
            } else {
                busyStores.remove(.epic)
            }
            let isSteamRunning = activity(of: SteamClient.gameID) == .running
            if hasSteam, isSteamRunning || isSteamRunning != wasSteamRunning {
                await followSteamDownloads(isSteamRunning: isSteamRunning)
                wasSteamRunning = isSteamRunning
            }
            try? await Task.sleep(for: Self.storeWatchInterval)
        }
    }

    func isUsingLotsOfPower(_ store: LibraryStore) -> Bool {
        busyStores.contains(store)
    }

    func gameCounts(of store: LibraryStore) -> (games: Int, installed: Int)? {
        switch store {
        case .steam:
            let installed = entries.filter { $0.steamAppID != nil }.count
            return (installed + uninstalledSteamGames.count, installed)
        case .epic:
            return (epicGames.count, epicGames.filter(\.isInstalled).count)
        case .rockstar:
            return nil
        }
    }

    func runningGames(of store: LibraryStore) -> [String] {
        switch store {
        case .steam:
            entries.filter { $0.steamAppID != nil && activity(of: $0.id).isActive }.map(\.displayName)
        case .epic:
            activeEpicGames.map(\.title)
        case .rockstar:
            []
        }
    }

    func closeStore(_ store: LibraryStore) {
        let launcher = store.launcher
        activities[launcher] = .stopping
        Task {
            do {
                guard let prefix = try await prefixes.prefix(for: launcher) else {
                    return
                }
                try await healthyRuntime(for: launcher).terminateProcesses(in: prefix.wineprefix)
            } catch {
                report(error)
            }
        }
    }

    private func processes(of store: LibraryStore) async -> StoreProcesses? {
        let isSetUp = store == .steam ? hasSteam : hasEpicGamesLauncher
        guard isSetUp, let wineprefix = try? await prefixes.prefix(for: store.launcher)?.wineprefix else {
            return nil
        }
        let launcher: URL
        let background: [URL]
        let games: [String: URL]
        if store == .steam {
            launcher = wineprefix.appending(path: SteamClient.clientRelativePath)
            background = [launcher.deletingLastPathComponent()]
            games = Dictionary(
                entries.filter { $0.steamAppID != nil }.map { ($0.id.rawValue, $0.gameFolder) },
                uniquingKeysWith: { first, _ in first })
        } else {
            launcher = wineprefix.appending(path: EpicGamesLauncher.setup.clientRelativePath)
            background = EpicLibrary.backgroundFolders(in: wineprefix)
            games = Dictionary(
                epicGames.compactMap { game in game.installFolder.map { (game.gameID.rawValue, $0) } },
                uniquingKeysWith: { first, _ in first })
        }
        let launcherPaths = [launcher.path] + (WindowsPath.string(for: launcher, in: wineprefix).map { [$0] } ?? [])
        let backgroundPaths = background.flatMap { WindowsPath.programPrefixes(in: $0, wineprefix: wineprefix) }
        let gamePaths = games.mapValues { WindowsPath.programPrefixes(in: $0, wineprefix: wineprefix) }
        let all = launcherPaths + backgroundPaths + gamePaths.values.flatMap { $0 }
        guard let programs = try? await WindowsProcessList().programs(runningFrom: all) else {
            return nil
        }
        return StoreProcesses.sort(programs, launcher: launcherPaths, background: backgroundPaths, games: gamePaths)
    }

    private func followSteam(_ processes: StoreProcesses) {
        if processes.isLauncherRunning, !activity(of: SteamClient.gameID).isActive {
            Task { await followSteamClientOutsideSusi() }
        }
        for entry in entries where processes.gameSeconds[entry.id.rawValue] != nil && !activity(of: entry.id).isActive {
            Task { await followSteamGameIfRunning(entry) }
        }
    }

    private func followEpic(_ processes: StoreProcesses, watchdogs: inout [GameID: FreezeWatchdog]) {
        let launcher = EpicGamesLauncher.gameID
        if runningSupervisors[launcher] == nil {
            let current = activity(of: launcher)
            if processes.isLauncherRunning, !current.isActive {
                activities[launcher] = .running
            } else if !processes.isLauncherRunning, [.running, .stopping].contains(current) {
                activities[launcher] = .closed
            }
        }
        let now = ContinuousClock.now
        for game in epicGames {
            let id = game.gameID
            guard let seconds = processes.gameSeconds[id.rawValue] else {
                if activity(of: id).isActive {
                    activities[id] = .closed
                }
                watchdogs[id] = nil
                frozenGames.remove(id)
                continue
            }
            if !activity(of: id).isActive {
                activities[id] = .running
            }
            var watchdog = watchdogs[id] ?? FreezeWatchdog(startedAt: now)
            if watchdog.check(processorSeconds: seconds, at: now) == .frozen {
                frozenGames.insert(id)
            } else {
                frozenGames.remove(id)
            }
            watchdogs[id] = watchdog
        }
    }

    private func markBusy(_ store: LibraryStore, _ processes: StoreProcesses, load: inout BackgroundLoad) {
        let isBusy = load.isBusy(processorSeconds: processes.backgroundSeconds, at: .now)
        if isBusy, processes.gameSeconds.isEmpty {
            busyStores.insert(store)
        } else {
            busyStores.remove(store)
        }
    }
}
