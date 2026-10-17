import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import RuntimeKit

extension AppModel {
    static let goodRunMinimum = Duration.seconds(600)

    func backendInUse(by entry: LibraryEntry) -> GraphicsBackend {
        let ownerID = entry.steamAppID == nil ? entry.id : SteamClient.gameID
        let owner = entries.first { $0.id == ownerID } ?? entry
        return owner.programBackends?[entry.executable.lastPathComponent] ?? owner.effectiveGraphicsBackend
    }

    func recordGoodRun(of game: GameID, lasting duration: Duration) {
        guard duration >= Self.goodRunMinimum, endedCleanly(game),
            let index = entries.firstIndex(where: { $0.id == game })
        else {
            return
        }
        entries[index].goodRun = GoodRun(
            backend: backendInUse(by: entries[index]), minutes: Int(duration / .seconds(60)), endedAt: Date())
        saveLibrary()
    }

    @discardableResult
    public func shareSetup(of game: GameID, to destination: URL) async -> Bool {
        guard let entry = entries.first(where: { $0.id == game }) else {
            return false
        }
        do {
            let setup = try await sharedSetup(for: entry)
            let redactor = try makeRedactor()
            try await Task.detached {
                try Self.writeArchive(SetupSharing.files(for: setup), redactedBy: redactor, to: destination)
            }.value
            return true
        } catch {
            report(error)
            return false
        }
    }

    private func endedCleanly(_ game: GameID) -> Bool {
        switch activity(of: game) {
        case .finished(.exited(code: 0)), .finished(.stoppedByUser), .closed:
            true
        default:
            false
        }
    }

    private func sharedSetup(for entry: LibraryEntry) async throws -> SharedSetup {
        let runtime = try await healthyRuntime(for: entry.steamAppID == nil ? entry.id : SteamClient.gameID)
        let executable = entry.executable
        let runner = entries.first { $0.id == (entry.steamAppID == nil ? entry.id : SteamClient.gameID) } ?? entry
        let available = availableBackends(for: runner)
        let (fingerprint, advice) = try await Task.detached {
            (
                try FileFingerprint.sha256(of: executable),
                GameSetupAdvisor.advice(for: GameInspector.inspect(executable), available: available)
            )
        }.value
        let status = runtimeStatuses.first { $0.installation == runtime.installation }
        guard case .healthy(let info) = status?.health else {
            throw LaunchError.runtimeUnavailable(.missingFiles(path: runtime.installation.path))
        }
        return SharedSetup(
            entry: entry, backend: backendInUse(by: entry),
            programOverrides: entry.steamAppID == nil
                ? (entry.programBackends ?? [:]).filter { $0.key != executable.lastPathComponent } : [:],
            components: entry.steamAppID == nil ? entry.components ?? [] : advice.components,
            executableSHA256: fingerprint, runtimeVersion: SetupSharing.versionNumber(in: info.version),
            runtimeBuild: RuntimeNaming.displayName(for: runtime.installation), host: host,
            testedOn: Self.dayFormat.string(from: entry.goodRun?.endedAt ?? Date()))
    }

    private static var dayFormat: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }

    private nonisolated static func writeArchive(
        _ files: [String: Data], redactedBy redactor: Redactor, to destination: URL
    ) throws {
        let staging = FileManager.default.temporaryDirectory.appending(path: "SusiSetup-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: staging) }
        let contents = staging.appending(path: destination.deletingPathExtension().lastPathComponent)
        for (path, data) in files {
            let file = contents.appending(path: path)
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(redactor.redact(String(bytes: data, encoding: .utf8) ?? "").utf8).write(to: file)
        }
        try FolderArchive.zip(contents, to: destination)
    }
}
