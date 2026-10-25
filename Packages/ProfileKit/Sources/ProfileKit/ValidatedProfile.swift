import CoreModels
import Foundation

public struct ValidatedProfile: Sendable, Equatable {
    public let document: ProfileDocument

    init(document: ProfileDocument) {
        self.document = document
    }

    public var profileID: ProfileID {
        ProfileID(document.profileId)
    }

    public var runtimeID: RuntimeID {
        RuntimeID(document.runtime.runtimeId)
    }

    public var components: [WindowsComponentID] {
        (document.dependencies ?? []).compactMap(WindowsComponentID.init(rawValue:))
    }

    public var workarounds: [WorkaroundID] {
        (document.compatibility.workarounds ?? []).compactMap(WorkaroundID.init(rawValue:))
    }

    public func executableURL(inGameFolder gameFolder: URL) throws -> URL {
        try resolve(document.installation.executableRelativePath, in: gameFolder)
    }

    public func workingDirectoryURL(inGameFolder gameFolder: URL) throws -> URL? {
        try document.installation.workingDirectoryRelativePath.map { try resolve($0, in: gameFolder) }
    }

    private func resolve(_ relativePath: String, in gameFolder: URL) throws -> URL {
        let root = try Self.resolvingExistingSymlinks(gameFolder, relativePath: relativePath)
        let candidate = try Self.resolvingExistingSymlinks(
            root.appending(path: relativePath), relativePath: relativePath)
        guard candidate.path.hasPrefix(root.path + "/") else {
            throw ProfileValidationError.pathOutsideGameFolder(relativePath)
        }
        return candidate
    }

    private static func resolvingExistingSymlinks(_ url: URL, relativePath: String) throws -> URL {
        var existing = url.standardizedFileURL
        var missing: [String] = []
        while !itemExists(existing), existing.pathComponents.count > 1 {
            missing.insert(existing.lastPathComponent, at: 0)
            existing = existing.deletingLastPathComponent()
        }
        let resolved = existing.resolvingSymlinksInPath()
        guard !isSymbolicLink(resolved) else {
            throw ProfileValidationError.pathOutsideGameFolder(relativePath)
        }
        return missing.reduce(resolved) { $0.appending(path: $1) }.standardizedFileURL
    }

    private static func itemExists(_ url: URL) -> Bool {
        (try? FileManager.default.attributesOfItem(atPath: url.path)) != nil
    }

    private static func isSymbolicLink(_ url: URL) -> Bool {
        let type = try? FileManager.default.attributesOfItem(atPath: url.path)[.type] as? FileAttributeType
        return type == .typeSymbolicLink
    }
}
