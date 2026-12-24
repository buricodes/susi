import CoreModels
import Foundation
import ProfileKit

enum UserProfileBuilder {
    static let fallbackIdentifier = "game"

    static func identifier(for name: String, avoiding existing: Set<GameID>) -> GameID {
        let slug = slug(for: name)
        let base = slug.count >= ProfileRules.profileIDLength.lowerBound ? slug : "\(fallbackIdentifier)-\(slug)"
        let trimmed = String(base.prefix(ProfileRules.profileIDLength.upperBound - 4)).trimmingCharacters(in: ["-"])
        var candidate = trimmed
        var suffix = 2
        while existing.contains(GameID(candidate)) {
            candidate = "\(trimmed)-\(suffix)"
            suffix += 1
        }
        return GameID(candidate)
    }

    static func validatedProfile(
        for entry: LibraryEntry, runtimeID: RuntimeID, programArguments: [String: [String]] = [:]
    ) throws -> ValidatedProfile {
        let profile: [String: Any] = [
            "schemaVersion": ProfileRules.supportedSchemaVersion,
            "profileId": entry.id.rawValue,
            "profileVersion": 1,
            "displayName": entry.displayName,
            "installation": ["method": "existingFolder", "executableRelativePath": entry.executableName],
            "runtime": ["runtimeId": runtimeID.rawValue],
            "graphics": graphics(for: entry),
            "dependencies": (entry.components ?? []).map(\.rawValue),
            "launch": ["arguments": entry.arguments, "programArguments": programArguments],
            "compatibility": ["status": CompatibilityStatus.untested.rawValue],
        ]
        let data = try JSONSerialization.data(withJSONObject: profile)
        return try ProfileValidator(supportedRuntimes: [runtimeID]).validate(data)
    }

    private static func graphics(for entry: LibraryEntry) -> [String: Any] {
        var graphics: [String: Any] = ["backend": entry.effectiveGraphicsBackend.rawValue]
        if let overrides = entry.programBackends, !overrides.isEmpty {
            graphics["programOverrides"] = overrides.mapValues(\.rawValue)
        }
        return graphics
    }

    private static func slug(for name: String) -> String {
        let folded = name.folding(
            options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_GB"))
        let words = folded.lowercased().split { !($0.isASCII && ($0.isLetter || $0.isNumber)) }
        return words.joined(separator: "-")
    }
}
