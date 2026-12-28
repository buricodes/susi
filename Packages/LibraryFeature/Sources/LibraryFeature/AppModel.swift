import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import Observation
import PersistenceKit
import PrefixKit
import ProfileKit
import RuntimeKit

@MainActor
@Observable
public final class AppModel {
    public struct LaunchSummary: Sendable, Equatable {
        public let logs: URL
        public var outcome: LaunchOutcome?
        public var findings: [LogFinding] = []

        public var problemCategory: FailureCategory? {
            findings.first?.category ?? outcome?.failureCategory
        }
    }

    public struct PendingRemoval: Sendable, Equatable {
        public let entry: LibraryEntry
        public let prefixDeletion: PrefixManager.DeletionRequest?
    }

    public struct InstallProgress: Sendable, Equatable {
        public enum Stage: Sendable, Equatable {
            case downloading
            case settingUp
            case unpacking
            case installing
            case choosingProgram(candidates: [URL], driveC: URL)
            case failed(message: String)
        }

        public let gameID: GameID
        public let displayName: String
        public var stage: Stage
        public var kind = ProgramKind.game
        public var installer: URL?
    }

    public internal(set) var entries: [LibraryEntry] = []
    public internal(set) var installProgress: InstallProgress?
    public internal(set) var activities: [GameID: GameActivity] = [:]
    public internal(set) var lastLaunches: [GameID: LaunchSummary] = [:]
    public internal(set) var runtimeStatuses: [RuntimeManager.Status] = []
    public internal(set) var settings: AppSettings
    public internal(set) var problem: String?
    public internal(set) var isImportingD3DMetal = false
    public internal(set) var frozenGames: Set<GameID> = []
    public internal(set) var runtimeReleases: [RuntimeRelease] = []
    public internal(set) var runtimeInstall: RuntimeInstallProgress?
    public internal(set) var hasCheckedRuntimes = false
    public internal(set) var isShowingWelcome = false
    public internal(set) var ownedSteamGames: [OwnedSteamGame] = []
    var steamDownloads: [SteamDownload] = []
    var askedSteamInstalls: [Int: StoreDownload.Stage] = [:]
    public internal(set) var epicGames: [EpicGame] = []
    public let host = HostInfo.current()

    let environment: AppEnvironment
    let store: JSONDocumentStore
    let prefixes: PrefixManager
    var supervisors: [URL: LaunchSupervisor] = [:]
    var runningSupervisors: [GameID: LaunchSupervisor] = [:]
    var activeInstaller: GameInstaller?
    var catalogue = ProfileCatalogue(profiles: [])
    var steamUpdateRestarts = 0
    @ObservationIgnored var steamUpdateWatch: Task<Void, Never>?
    var handedOverGames: Set<GameID> = []
    var busyStores: Set<LibraryStore> = []

    public init(environment: AppEnvironment) {
        self.environment = environment
        self.store = JSONDocumentStore(directory: environment.stateFolder)
        self.prefixes = PrefixManager(root: environment.prefixesFolder)
        self.settings = AppSettings.defaults(for: environment)
    }

    public func load() async {
        do {
            settings =
                try store.load(AppSettings.self, named: AppSettings.name) ?? AppSettings.defaults(for: environment)
            entries = try store.load(LibraryDocument.self, named: LibraryDocument.name)?.entries ?? []
        } catch {
            report(error)
        }
        if let root = environment.catalogueRoot {
            runtimeReleases = RuntimeRelease.catalogue(
                in: root.appending(path: "Runtimes", directoryHint: .isDirectory))
            catalogue = await Task.detached {
                ProfileCatalogue.load(
                    from: root.appending(path: "Profiles", directoryHint: .isDirectory),
                    validator: ProfileValidator(
                        supportedRuntimes: [WineRuntime.runtimeID], testRecords: TestRecordLoader(root: root)))
            }.value
        }
        await refreshRuntimes()
        isShowingWelcome = !settings.hasSeenWelcome
        await findSteamGames()
        await findEpicGames()
        Task { await watchStores() }
    }

    public func activity(of game: GameID) -> GameActivity {
        activities[game] ?? .idle
    }

    public func dismissProblem() {
        problem = nil
    }

    public func refreshRuntimes() async {
        let manager = RuntimeManager(detector: WineRuntimeDetector(searchFolders: settings.runtimeSearchFolders))
        runtimeStatuses = await manager.refresh()
        hasCheckedRuntimes = true
    }

    public func setRuntimeSearchFolders(_ folders: [URL]) async {
        settings.runtimeSearchFolders = folders
        save(settings, named: AppSettings.name)
        await refreshRuntimes()
    }

    public func showsPerformanceOverlay(_ game: GameID) -> Bool {
        settings.performanceOverlayGames.contains(game)
    }

    public func setPerformanceOverlay(_ isOn: Bool, for game: GameID) {
        guard isOn != showsPerformanceOverlay(game) else {
            return
        }
        settings.performanceOverlayGames =
            isOn
            ? settings.performanceOverlayGames + [game] : settings.performanceOverlayGames.filter { $0 != game }
        save(settings, named: AppSettings.name)
    }

    public func finishWelcome() {
        isShowingWelcome = false
        guard !settings.hasSeenWelcome else {
            return
        }
        settings.hasSeenWelcome = true
        save(settings, named: AppSettings.name)
    }

    public func preferRuntime(_ installation: URL) {
        settings.preferredRuntime = installation
        save(settings, named: AppSettings.name)
    }

    @discardableResult
    public func addGame(executable: URL, displayName: String, kind: ProgramKind = .game) async -> LibraryEntry? {
        await add(
            LibraryEntry(
                id: UserProfileBuilder.identifier(for: displayName, avoiding: takenIdentifiers),
                displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines),
                gameFolder: executable.deletingLastPathComponent(), executableName: executable.lastPathComponent,
                arguments: [], programKind: kind))
    }

    func add(_ newEntry: LibraryEntry) async -> LibraryEntry? {
        var entry = newEntry
        if let profile = await catalogueProfile(for: entry.executable) {
            entry.catalogueProfileID = profile.profileID
            entry.graphicsBackend = profile.document.graphics.backend
            entry.programBackends = profile.document.graphics.programOverrides
            entry.components = profile.components.isEmpty ? nil : profile.components
            entry.arguments = profile.document.launch?.arguments ?? entry.arguments
        } else {
            let advice = await advice(for: entry.executable, runningIn: entry)
            entry.graphicsBackend = await chromiumBackend(for: entry) ?? advice.backend ?? entry.graphicsBackend
            entry.components = advice.components.isEmpty ? entry.components : advice.components
        }
        do {
            _ = try UserProfileBuilder.validatedProfile(for: entry, runtimeID: WineRuntime.runtimeID)
        } catch {
            report(error)
            return nil
        }
        entries.append(entry)
        saveLibrary()
        return entry
    }

    private func catalogueProfile(for executable: URL) async -> ValidatedProfile? {
        let catalogue = catalogue
        let fingerprint = await Task.detached { try? FileFingerprint.sha256(of: executable) }.value
        return fingerprint.flatMap(catalogue.profile(matchingSHA256:))
    }

    public func updateArguments(of game: GameID, to arguments: [String]) {
        guard let index = entries.firstIndex(where: { $0.id == game }), entries[index].arguments != arguments else {
            return
        }
        entries[index].arguments = arguments
        saveLibrary()
    }

    public func updateRuntime(of game: GameID, to installation: URL?) {
        guard let index = entries.firstIndex(where: { $0.id == game }),
            entries[index].runtimeInstallation != installation
        else {
            return
        }
        entries[index].runtimeInstallation = installation
        saveLibrary()
    }

    public func updateComponents(of game: GameID, to components: [WindowsComponentID]) {
        guard let index = entries.firstIndex(where: { $0.id == game }) else {
            return
        }
        entries[index].components = components.isEmpty ? nil : components
        saveLibrary()
    }

    public func updateGraphics(of game: GameID, backend: GraphicsBackend, programBackends: [String: GraphicsBackend]) {
        guard let index = entries.firstIndex(where: { $0.id == game }) else {
            return
        }
        var changed = entries[index]
        changed.graphicsBackend = backend
        changed.programBackends = programBackends.isEmpty ? nil : programBackends
        do {
            _ = try UserProfileBuilder.validatedProfile(for: changed, runtimeID: WineRuntime.runtimeID)
        } catch {
            report(error)
            return
        }
        entries[index] = changed
        saveLibrary()
    }

    func hasProgram(named name: String, in entry: LibraryEntry) async -> Bool {
        let folder = entry.gameFolder
        return await Task.detached {
            InstalledProgramFinder.executables(under: folder).contains {
                $0.lastPathComponent.caseInsensitiveCompare(name) == .orderedSame
            }
        }.value
    }

    public func prepareRemoval(of game: GameID) async -> PendingRemoval? {
        guard let entry = entries.first(where: { $0.id == game }), !activity(of: game).isActive else {
            return nil
        }
        do {
            return PendingRemoval(entry: entry, prefixDeletion: try await prefixes.requestDeletion(of: game))
        } catch PrefixError.notFound {
            return PendingRemoval(entry: entry, prefixDeletion: nil)
        } catch {
            report(error)
            return nil
        }
    }

    public func confirmRemoval(_ removal: PendingRemoval, deletingPrefix: Bool) async {
        if deletingPrefix, let deletion = removal.prefixDeletion {
            do {
                try await prefixes.delete(confirming: deletion)
            } catch {
                report(error)
                return
            }
        }
        entries.removeAll { $0.id == removal.entry.id }
        activities[removal.entry.id] = nil
        lastLaunches[removal.entry.id] = nil
        saveLibrary()
    }

    func saveLibrary() {
        save(LibraryDocument(entries: entries), named: LibraryDocument.name)
    }

    func save(_ document: some VersionedDocument, named name: String) {
        do {
            try store.save(document, named: name)
        } catch {
            report(error)
        }
    }

    func report(_ error: any Error) {
        problem = (error as? any UserFacingError)?.userMessage ?? "\(error)"
    }
}
