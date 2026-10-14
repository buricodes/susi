import CoreModels
import DiagnosticsKit
import Foundation

extension AppModel {
    static let developmentVersion = "development"

    @discardableResult
    public func exportDiagnostics(of game: GameID, to destination: URL) async -> Bool {
        guard let entry = entries.first(where: { $0.id == game }) else {
            return false
        }
        do {
            let bundle = DiagnosticsBundle(redactor: try makeRedactor())
            let logs = try LaunchLogDirectory.gameDirectory(in: environment.logsFolder, for: game)
            let report = diagnosticsReport(for: entry)
            try await Task.detached { try bundle.write(report: report, launchesIn: logs, to: destination) }.value
            return true
        } catch {
            report(error)
            return false
        }
    }

    private func diagnosticsReport(for entry: LibraryEntry) -> DiagnosticsReport {
        DiagnosticsReport(
            createdAt: Date(),
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
                ?? Self.developmentVersion,
            host: host, game: entry,
            runtimes: runtimeStatuses.map { DiagnosticsReport.Runtime($0, preferred: settings.preferredRuntime) },
            lastOutcome: lastLaunches[entry.id]?.outcome, findings: lastLaunches[entry.id]?.findings ?? [])
    }
}
