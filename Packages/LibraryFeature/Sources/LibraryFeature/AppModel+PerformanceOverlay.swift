import CoreModels

extension AppModel {
    public func showsPerformanceOverlay(_ game: GameID) -> Bool {
        settings.performanceOverlayGames.contains(game)
    }

    public func setPerformanceOverlay(_ isOn: Bool, for game: GameID) {
        guard isOn != showsPerformanceOverlay(game) else {
            return
        }
        settings.performanceOverlayGames =
            isOn
            ? settings.performanceOverlayGames + [game] : settings.performanceOverlayGames.filter { $0 != game }
        save(settings, named: AppSettings.name)
    }
}
