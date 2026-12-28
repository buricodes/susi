import CoreModels
import LaunchKit

struct SetupTrial: Equatable, Identifiable {
    enum State {
        case failed
        case current
        case next
        case untried
    }

    let backend: GraphicsBackend
    let state: State

    var id: GraphicsBackend {
        backend
    }

    static func list(ranked: [GraphicsBackend], failed: [GraphicsBackend], current: GraphicsBackend) -> [SetupTrial] {
        let all = ranked.contains(current) ? ranked : [current] + ranked
        let next = all.first { $0 != current && !failed.contains($0) }
        return all.map { backend in
            if backend == current {
                SetupTrial(backend: backend, state: .current)
            } else if failed.contains(backend) {
                SetupTrial(backend: backend, state: .failed)
            } else {
                SetupTrial(backend: backend, state: backend == next ? .next : .untried)
            }
        }
    }
}

extension AppModel {
    func setupTrials(of entry: LibraryEntry) async -> [SetupTrial] {
        let ownerID = entry.steamAppID == nil ? entry.id : SteamClient.gameID
        let available = availableBackends(for: entries.first { $0.id == ownerID } ?? entry)
        let executable = entry.executable
        let ranked = await Task.detached {
            GameSetupAdvisor.backends(for: GameInspector.inspect(executable), available: available)
        }.value
        return SetupTrial.list(ranked: ranked, failed: entry.failedBackends ?? [], current: backendInUse(by: entry))
    }
}
