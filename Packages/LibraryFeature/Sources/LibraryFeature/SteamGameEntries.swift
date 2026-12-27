import CoreModels
import Foundation
import LaunchKit
import ProfileKit
import RuntimeKit

enum SteamGameEntries {
    static func merged(
        _ entries: [LibraryEntry], with games: [SteamGame], catalogue: ProfileCatalogue, keeping active: Set<GameID>
    ) -> [LibraryEntry] {
        let installed = Set(games.map(\.appID))
        var result = entries.filter { entry in
            entry.steamAppID.map { installed.contains($0) || active.contains(entry.id) } ?? true
        }
        for game in games {
            if let index = result.firstIndex(where: { $0.steamAppID == game.appID }) {
                result[index] =
                    validated(entry(for: game, replacing: result[index], catalogue: catalogue)) ?? result[index]
            } else if let entry = validated(newEntry(for: game, avoiding: Set(result.map(\.id)), catalogue: catalogue))
            {
                result.append(entry)
            }
        }
        return result
    }

    private static func newEntry(for game: SteamGame, avoiding taken: Set<GameID>, catalogue: ProfileCatalogue)
        -> LibraryEntry
    {
        var entry = LibraryEntry(
            id: UserProfileBuilder.identifier(for: game.name, avoiding: taken.union([SteamClient.gameID])),
            displayName: game.name, gameFolder: game.installFolder, executableName: game.programRelativePath,
            arguments: [], steamAppID: game.appID)
        if let profile = catalogue.profile(matchingSteamAppID: game.appID) {
            entry.catalogueProfileID = profile.profileID
            entry.arguments = profile.document.launch?.arguments ?? []
        }
        return entry
    }

    private static func entry(for game: SteamGame, replacing existing: LibraryEntry, catalogue: ProfileCatalogue)
        -> LibraryEntry
    {
        var entry = LibraryEntry(
            id: existing.id, displayName: game.name, gameFolder: game.installFolder,
            executableName: game.programRelativePath, arguments: existing.arguments, steamAppID: game.appID)
        entry.catalogueProfileID =
            existing.catalogueProfileID ?? catalogue.profile(matchingSteamAppID: game.appID)?.profileID
        entry.failedBackends = existing.failedBackends
        entry.goodRun = existing.goodRun
        return entry
    }

    static func wantsD3DMetal(starting program: String, client: LibraryEntry, perProgram: Bool) -> Bool {
        guard perProgram else {
            return (client.programBackends?[program] ?? client.effectiveGraphicsBackend) == .d3dmetal
        }
        return client.effectiveGraphicsBackend == .d3dmetal
            || client.programBackends?.values.contains(.d3dmetal) == true
    }

    static func session(of client: LibraryEntry, d3dmetal: Bool) -> LibraryEntry {
        guard !d3dmetal else {
            return client
        }
        var session = client
        let withoutD3DMetal = { (backend: GraphicsBackend) in backend == .d3dmetal ? GraphicsBackend.dxmt : backend }
        session.graphicsBackend = client.graphicsBackend.map(withoutD3DMetal)
        session.programBackends = client.programBackends?.mapValues(withoutD3DMetal)
        return session
    }

    static func settings(from profile: ValidatedProfile, program: String) -> [String: SetupAdvice] {
        let graphics = profile.document.graphics
        var settings = (graphics.programOverrides ?? [:]).mapValues { SetupAdvice(backend: $0, components: []) }
        settings[program] = SetupAdvice(backend: graphics.backend, components: profile.components)
        return settings
    }

    static func advised(_ steam: LibraryEntry, with advice: [String: SetupAdvice]) -> LibraryEntry {
        var result = steam
        for (program, setup) in advice.sorted(by: { $0.key < $1.key }) {
            var candidate = result
            var overrides = candidate.programBackends ?? [:]
            if let backend = setup.backend, backend != steam.effectiveGraphicsBackend, overrides[program] == nil {
                overrides[program] = backend
                candidate.programBackends = overrides
            }
            let components = candidate.components ?? []
            let missing = setup.components.filter { !components.contains($0) }
            if !missing.isEmpty {
                candidate.components = components + missing
            }
            result = validated(candidate) ?? result
        }
        return result
    }

    private static func validated(_ entry: LibraryEntry) -> LibraryEntry? {
        (try? UserProfileBuilder.validatedProfile(for: entry, runtimeID: WineRuntime.runtimeID)).map { _ in entry }
    }
}
