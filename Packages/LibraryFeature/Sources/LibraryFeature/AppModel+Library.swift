import CoreModels
import Foundation
import LaunchKit

extension AppModel {
    func artwork(_ kind: SteamArtwork.Kind, for entry: LibraryEntry) async -> URL? {
        guard let appID = entry.steamAppID else {
            return nil
        }
        return await artwork(kind, appID: appID)
    }

    func steamDetails(for entry: LibraryEntry) async -> SteamGameDetails? {
        guard let appID = entry.steamAppID else {
            return nil
        }
        do {
            guard let wineprefix = try await prefixes.prefix(for: SteamClient.gameID)?.wineprefix else {
                return nil
            }
            return await Task.detached { SteamGameDetails.read(appID: appID, in: wineprefix) }.value
        } catch {
            report(error)
            return nil
        }
    }

    func artwork(_ kind: SteamArtwork.Kind, appID: Int) async -> URL? {
        do {
            guard let wineprefix = try await prefixes.prefix(for: SteamClient.gameID)?.wineprefix else {
                return nil
            }
            return await Task.detached { SteamArtwork.image(kind, appID: appID, in: wineprefix) }.value
        } catch {
            report(error)
            return nil
        }
    }

    public func setShowsPopularGames(_ isOn: Bool) {
        guard isOn == settings.hidesPopularGames else {
            return
        }
        settings.hidesPopularGames = !isOn
        save(settings, named: AppSettings.name)
    }

    var defaultRuntimeName: String? {
        settings.preferredRuntime.map(RuntimeNaming.displayName)
            ?? runtimeStatuses.first.map { RuntimeNaming.displayName(for: $0.installation) }
    }

    func runtimeName(for entry: LibraryEntry) -> String {
        guard LibraryQuery.store(of: entry) != .steam else {
            return "Steam environment"
        }
        return entry.runtimeInstallation.map(RuntimeNaming.displayName) ?? defaultRuntimeName ?? "None"
    }

    func graphicsName(for entry: LibraryEntry) -> String {
        entry.steamAppID == nil ? backendInUse(by: entry).displayName : "Set in Steam"
    }
}

extension GraphicsBackend {
    var displayName: String {
        switch self {
        case .dxmt: "DXMT (Metal)"
        case .wined3d: "Wine’s own (wined3d)"
        case .d3dmetal: "D3DMetal (DirectX 12)"
        case .dxvk: "DXVK"
        }
    }
}
