import Foundation

public enum ProcessEnvironment {
    static let hostOnlyNames: Set<String> = ["NoDefaultCurrentDirectoryInExePath"]
    static let hostOnlyPrefixes = ["WINE"]

    public static func environment(
        for command: ProcessCommand, inheriting host: [String: String] = ProcessInfo.processInfo.environment
    ) -> [String: String] {
        host.filter { name, _ in !isHostOnly(name) }.merging(command.environment) { _, commandValue in commandValue }
    }

    private static func isHostOnly(_ name: String) -> Bool {
        hostOnlyNames.contains(name) || hostOnlyPrefixes.contains { name.hasPrefix($0) }
    }
}
