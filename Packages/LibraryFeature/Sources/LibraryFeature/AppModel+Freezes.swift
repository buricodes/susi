import CoreModels
import Foundation
import LaunchKit

extension AppModel {
    static let everySetupTried =
        "Susi has tried every graphics setup it knows for this game. Use Export Diagnostics… and share the file "
        + "so the game can be looked at. Pressing Try Another Setup again starts from the first setup."
    static let idlePollInterval = Duration.milliseconds(200)

    public func canTryAnotherSetup(_ game: GameID) -> Bool {
        guard !ClientSetup.isClient(game) else {
            return false
        }
        return switch activity(of: game) {
        case .running:
            frozenGames.contains(game)
        case .finished(.crashed), .finished(.programCrashed):
            true
        case .closed:
            closedEarly(game)
        default:
            false
        }
    }

    public func isNotResponding(_ game: GameID) -> Bool {
        frozenGames.contains(game) && activity(of: game) == .running
    }

    public func statusTitle(of game: GameID) -> String {
        isNotResponding(game) ? "Not responding" : activity(of: game).title
    }

    public func statusKind(of game: GameID) -> GameActivity.Kind {
        isNotResponding(game) ? .bad : activity(of: game).kind
    }

    public func tryAnotherSetup(for game: GameID) {
        guard canTryAnotherSetup(game), let entry = entries.first(where: { $0.id == game }) else {
            return
        }
        frozenGames.remove(game)
        Task { await switchSetup(of: entry) }
    }

    func watchForFreezes(of entry: LibraryEntry) {
        guard !ClientSetup.isClient(entry.id), entry.kind == .game else {
            return
        }
        Task {
            defer { frozenGames.remove(entry.id) }
            let owner = entry.steamAppID == nil ? entry.id : SteamClient.gameID
            guard let wineprefix = try? await prefixes.prefix(for: owner)?.wineprefix else {
                return
            }
            let paths = WindowsPath.programPrefixes(in: entry.gameFolder, wineprefix: wineprefix)
            let processes = WindowsProcessList()
            let started = ContinuousClock.now
            var watchdog = FreezeWatchdog(startedAt: started)
            var wasFrozen = false
            while activity(of: entry.id) == .running {
                try? await Task.sleep(for: FreezeWatchdog.checkInterval)
                guard let programs = try? await processes.programs(runningFrom: paths), !programs.isEmpty else {
                    continue
                }
                let used = programs.map(\.processorSeconds).reduce(0, +)
                if watchdog.check(processorSeconds: used, at: .now) == .frozen {
                    wasFrozen = true
                    frozenGames.insert(entry.id)
                } else {
                    frozenGames.remove(entry.id)
                }
            }
            if !wasFrozen {
                recordGoodRun(of: entry.id, lasting: .now - started)
            }
        }
    }

    func waitUntilIdle(_ game: GameID) async {
        while activity(of: game).isActive {
            try? await Task.sleep(for: Self.idlePollInterval)
        }
    }

    private func switchSetup(of entry: LibraryEntry) async {
        let ownerID = entry.steamAppID == nil ? entry.id : SteamClient.gameID
        guard let owner = entries.first(where: { $0.id == ownerID }) else {
            return
        }
        let program = entry.executable.lastPathComponent
        let current = backendInUse(by: entry)
        let tried = (entry.failedBackends ?? []) + [current]
        let executable = entry.executable
        let available = availableBackends(for: owner)
        let next = await Task.detached {
            GameSetupAdvisor.nextBackend(for: GameInspector.inspect(executable), available: available, tried: tried)
        }.value
        guard let next else {
            remember(failed: nil, for: entry.id)
            problem = Self.everySetupTried
            return
        }
        remember(failed: tried, for: entry.id)
        var overrides = owner.programBackends ?? [:]
        overrides[program] = entry.steamAppID == nil ? nil : next
        updateGraphics(
            of: ownerID, backend: entry.steamAppID == nil ? next : owner.effectiveGraphicsBackend,
            programBackends: overrides)
        await restart(entry)
    }

    private func remember(failed backends: [GraphicsBackend]?, for game: GameID) {
        guard let index = entries.firstIndex(where: { $0.id == game }) else {
            return
        }
        entries[index].failedBackends = backends
        saveLibrary()
    }

    private func restart(_ entry: LibraryEntry) async {
        stop(entry.id)
        await waitUntilIdle(entry.id)
        if entry.steamAppID != nil, activity(of: SteamClient.gameID) == .running {
            stop(SteamClient.gameID)
            await waitUntilIdle(SteamClient.gameID)
        }
        play(entry.id)
    }
}
