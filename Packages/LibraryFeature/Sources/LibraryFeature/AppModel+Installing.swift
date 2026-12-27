import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import PrefixKit
import RuntimeKit

extension AppModel {
    public func installGame(installer: URL, displayName: String, kind: ProgramKind = .game) {
        guard installProgress == nil else {
            return
        }
        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let game = UserProfileBuilder.identifier(for: name, avoiding: takenIdentifiers)
        installProgress = InstallProgress(
            gameID: game, displayName: name, stage: .settingUp, kind: kind, installer: installer)
        Task {
            let arguments = await Task.detached { WindowsExecutableInspector.silentInstallArguments(for: installer) }
                .value
            await runInstall(installer, for: game, arguments: arguments)
        }
    }

    @discardableResult
    public func finishInstall(choosing program: URL) async -> LibraryEntry? {
        guard let progress = installProgress else {
            return nil
        }
        let entry = await add(
            LibraryEntry(
                id: progress.gameID, displayName: progress.displayName, gameFolder: program.deletingLastPathComponent(),
                executableName: program.lastPathComponent, arguments: [], programKind: progress.kind))
        if entry != nil {
            installProgress = nil
        }
        return entry
    }

    public func cancelInstall() async {
        guard let progress = installProgress else {
            return
        }
        switch progress.stage {
        case .downloading, .settingUp, .unpacking, .installing:
            try? await activeInstaller?.cancel(progress.gameID)
        case .choosingProgram:
            await deletePrefix(of: progress.gameID)
            installProgress = nil
        case .failed:
            installProgress = nil
        }
    }

    func runInstall(
        _ installer: URL, for game: GameID, arguments: [String] = [], expecting program: String? = nil,
        on installation: URL? = nil
    ) async {
        do {
            let runtime =
                if let installation { try healthyRuntime(at: installation) } else { try await healthyRuntime() }
            let gameInstaller = GameInstaller(
                runtime: runtime, prefixes: prefixes, logsRoot: environment.logsFolder, redactor: try makeRedactor())
            activeInstaller = gameInstaller
            defer { activeInstaller = nil }
            let showPhase: @Sendable (InstallPhase) async -> Void = { [weak self] phase in
                await self?.showInstall(phase)
            }
            let installation = try await gameInstaller.install(
                installer, for: game, arguments: arguments, onPhase: showPhase)
            let expected = program.map { installation.prefix.wineprefix.appending(path: $0) }
            if let expected, FileManager.default.fileExists(atPath: expected.path) {
                await finishInstall(choosing: expected)
            } else if let program = Self.obviousProgram(
                among: installation.candidates, named: installProgress?.displayName ?? "")
            {
                await finishInstall(choosing: program)
            } else {
                installProgress?.stage = .choosingProgram(
                    candidates: installation.candidates,
                    driveC: installation.prefix.wineprefix.appending(path: "drive_c"))
            }
        } catch InstallError.cancelled {
            installProgress = nil
        } catch {
            installProgress?.stage = .failed(message: (error as? any UserFacingError)?.userMessage ?? "\(error)")
        }
    }

    static func obviousProgram(among candidates: [URL], named displayName: String) -> URL? {
        guard candidates.count > 1 else {
            return candidates.first
        }
        let name = comparable(displayName)
        let matches = candidates.filter { comparable($0.deletingPathExtension().lastPathComponent) == name }
        return matches.count == 1 ? matches.first : nil
    }

    private static func comparable(_ name: String) -> String {
        name.lowercased().filter { $0.isLetter || $0.isNumber }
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
