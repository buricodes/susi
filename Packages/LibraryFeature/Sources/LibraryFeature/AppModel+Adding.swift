import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import OSLog

private let logger = Logger(subsystem: "dev.susi.LibraryFeature", category: "adding")

struct InstalledCopy: Equatable {
    let bytes: Int?
    let installedAt: Date
}

extension Date {
    var namedDay: String {
        formatted(Date.RelativeFormatStyle(allowedFields: [.day, .week, .month, .year], presentation: .named))
    }
}

extension AppModel {
    var takenIdentifiers: Set<GameID> {
        Set(entries.map(\.id)).union([SteamClient.gameID, RockstarLauncher.gameID, EpicGamesLauncher.gameID])
    }

    func inspect(_ file: URL) async -> WindowsExecutableInfo {
        await Task.detached { WindowsExecutableInspector.inspect(file) }.value
    }

    func downloadedPrograms() async -> [DownloadedProgram] {
        let folder = environment.homeFolder.appending(path: "Downloads", directoryHint: .isDirectory)
        do {
            return try await Task.detached { try DownloadedPrograms.newest(in: folder) }.value
        } catch {
            logger.notice("The Downloads folder could not be read, so its programs are not offered")
            return []
        }
    }

    func installedCopy(of entry: LibraryEntry) async -> InstalledCopy? {
        do {
            guard let prefix = try await prefixes.prefix(for: entry.id) else {
                return nil
            }
            let program = entry.executable
            let wineprefix = prefix.wineprefix
            let bytes = await Task.detached {
                InstalledProgramFinder.installFolder(of: program, in: wineprefix).map(InstalledProgramFinder.size)
            }.value
            return InstalledCopy(bytes: bytes, installedAt: prefix.record.createdAt)
        } catch {
            report(error)
            return nil
        }
    }

    func lastOpened(_ game: GameID) async -> Date? {
        do {
            let logs = try LaunchLogDirectory.gameDirectory(in: environment.logsFolder, for: game)
            return await Task.detached { LaunchRecord.latestStart(in: logs) }.value
        } catch {
            report(error)
            return nil
        }
    }
}
