import Foundation

public enum LogClassifier {
    private struct Signature {
        let markers: [String]
        let finding: LogFinding
    }

    static let missingLibraryMarker = "err:module:import_dll Library "
    static let windowsSystemFolder = #"c:\\windows\\"#
    static let maximumMissingLibraries = 5

    private static let signatures = [
        Signature(markers: ["wine: Unhandled"], finding: .programCrash),
        Signature(
            markers: ["cross-process swapchain not supported", "of other process: not implemented"],
            finding: .crossProcessDrawing),
        Signature(
            markers: ["virtual_setup_exception stack overflow", "virtual_setup_exception nested exception"],
            finding: .exceptionStackFailure),
        Signature(
            markers: ["Unknown interface query 9d8e1289-d7b3-465f-8126-250e349af85d"],
            finding: .unsupportedSharedTexture),
    ]

    public static func findings(inLogAt url: URL) -> [LogFinding] {
        guard let data = FileManager.default.contents(atPath: url.path) else {
            return []
        }
        return findings(in: String(logData: data))
    }

    public static func findings(in log: String) -> [LogFinding] {
        signatures.filter { $0.markers.contains(where: log.contains) }.map(\.finding)
            + missingLibraries(in: log).map(LogFinding.missingLibrary)
    }

    private static func missingLibraries(in log: String) -> [String] {
        guard log.contains(missingLibraryMarker) else {
            return []
        }
        let names = log.split(separator: "\n").compactMap { line -> String? in
            guard let match = line.firstMatch(of: #/import_dll Library (\S+) \(which is needed by L"([^"]*)"/#),
                !match.2.lowercased().hasPrefix(windowsSystemFolder)
            else {
                return nil
            }
            return String(match.1)
        }
        return Array(Set(names.map { $0.lowercased() })).sorted().prefix(maximumMissingLibraries).map { $0 }
    }
}
