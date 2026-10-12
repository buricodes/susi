import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import PrefixKit
import RuntimeKit

extension AppModel {
    public func installGame(installer: URL, displayName: String) {
        guard installProgress == nil else {
            return
        }
        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let game = UserProfileBuilder.identifier(for: name, avoiding: Set(entries.map(\.id)))
        installProgress = InstallProgress(gameID: game, displayName: name, stage: .settingUp)
        Task { await runInstall(installer, for: game) }
    }

    @discardableResult
    public func finishInstall(choosing program: URL) -> LibraryEntry? {
        guard let progress = installProgress else {
            return nil
        }
        let entry = LibraryEntry(
            id: progress.gameID, displayName: progress.displayName, gameFolder: program.deletingLastPathComponent(),
            executableName: program.lastPathComponent, arguments: [])
        do {
            _ = try UserProfileBuilder.validatedProfile(for: entry, runtimeID: WineRuntime.runtimeID)
        } catch {
            report(error)
            return nil
        }
        entries.append(entry)
        saveLibrary()
        installProgress = nil
        return entry
    }

    public func cancelInstall() async {
        guard let progress = installProgress else {
            return
        }
        switch progress.stage {
        case .settingUp, .unpacking, .installing:
            try? await activeInstaller?.cancel(progress.gameID)
        case .choosingProgram:
            await deletePrefix(of: progress.gameID)
            installProgress = nil
        case .failed:
            installProgress = nil
        }
    }

    func runInstall(_ installer: URL, for game: GameID) async {
        do {
            let runtime = try await healthyRuntime()
            let gameInstaller = GameInstaller(
                runtime: runtime, prefixes: prefixes, logsRoot: environment.logsFolder, redactor: try makeRedactor())
            activeInstaller = gameInstaller
            defer { activeInstaller = nil }
            let installation = try await gameInstaller.install(installer, for: game) { [weak self] phase in
                await self?.showInstall(phase)
            }
            if installation.candidates.count == 1, let program = installation.candidates.first {
                finishInstall(choosing: program)
            } else {
                installProgress?.stage = .choosingProgram(
                    candidates: installation.candidates,
                    driveC: installation.prefix.wineprefix.appending(path: "drive_c"))
            }
        } catch {
            installProgress?.stage = .failed(message: (error as? any UserFacingError)?.userMessage ?? "\(error)")
        }
    }

    func showInstall(_ phase: InstallPhase) {
        switch phase {
        case .creatingEnvironment:
            installProgress?.stage = .settingUp
        case .unpacking:
            installProgress?.stage = .unpacking
        case .runningInstaller:
            installProgress?.stage = .installing
        }
    }

    func deletePrefix(of game: GameID) async {
        do {
            try await prefixes.delete(confirming: try await prefixes.requestDeletion(of: game))
        } catch {
            report(error)
        }
    }
}
