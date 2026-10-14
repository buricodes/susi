import Foundation

public struct DiagnosticsBundle: Sendable {
    public static let maximumLaunches = 5
    static let reportName = "report.json"
    static let excerptBytes = 512 * 1_024
    static let omissionNote = Data("\n[… middle of the log left out of this export …]\n".utf8)

    private let redactor: any Redacting

    public init(redactor: any Redacting) {
        self.redactor = redactor
    }

    public func write(report: some Encodable, launchesIn gameLogs: URL, to destination: URL) throws {
        let staging = FileManager.default.temporaryDirectory.appending(
            path: "SusiDiagnostics-\(UUID().uuidString)", directoryHint: .isDirectory)
        let contents = staging.appending(
            path: destination.deletingPathExtension().lastPathComponent, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: staging) }
        do {
            try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
            try writeRedacted(Self.encoded(report), to: contents.appending(path: Self.reportName))
            for launch in try Self.latestLaunches(in: gameLogs) {
                try copyLaunch(launch, into: contents.appending(path: launch.lastPathComponent))
            }
            try Self.zip(contents, to: destination)
        } catch {
            throw DiagnosticsError.exportFailed(path: destination.path, reason: "\(error)")
        }
    }

    private func copyLaunch(_ launch: URL, into folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for name in LaunchLogDirectory.fileNames {
            if let data = FileManager.default.contents(atPath: launch.appending(path: name).path) {
                try writeRedacted(Self.excerpt(of: data), to: folder.appending(path: name))
            }
        }
    }

    private func writeRedacted(_ data: Data, to file: URL) throws {
        try Data(redactor.redact(String(logData: data)).utf8).write(to: file)
    }

    static func excerpt(of data: Data) -> Data {
        guard data.count > excerptBytes * 2 else {
            return data
        }
        return data.prefix(excerptBytes) + omissionNote + data.suffix(excerptBytes)
    }

    private static func latestLaunches(in gameLogs: URL) throws -> [URL] {
        guard FileManager.default.fileExists(atPath: gameLogs.path) else {
            return []
        }
        let launches = try FileManager.default.contentsOfDirectory(at: gameLogs, includingPropertiesForKeys: nil)
        return Array(launches.sorted { $0.lastPathComponent > $1.lastPathComponent }.prefix(maximumLaunches))
    }

    private static func encoded(_ report: some Encodable) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(report)
    }

    private static func zip(_ folder: URL, to destination: URL) throws {
        var coordinationError: NSError?
        var copyError: (any Error)?
        let coordinator = NSFileCoordinator()
        coordinator.coordinate(readingItemAt: folder, options: .forUploading, error: &coordinationError) { archive in
            do {
                try replace(destination, with: archive)
            } catch {
                copyError = error
            }
        }
        if let failure = coordinationError ?? copyError {
            throw failure
        }
    }

    private static func replace(_ destination: URL, with archive: URL) throws {
        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.copyItem(at: archive, to: destination)
    }
}
