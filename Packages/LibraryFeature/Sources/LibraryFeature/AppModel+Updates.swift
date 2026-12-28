import Foundation
import UpdateKit

struct UpdateState: Equatable {
    enum Stage {
        case idle
        case checking
        case installing
    }

    var stage = Stage.idle
    var available: AppUpdate?
    var isShowingDetails = false
}

extension AppModel {
    static let updateInterval: TimeInterval = 24 * 60 * 60
    static let updateWatchInterval = Duration.seconds(60 * 60)
    static let busyMessage = "Close your games and stores first, and let running downloads finish. Then update Susi."

    var currentVersion: String? {
        updater?.current.description
    }

    func isUpdateCheckDue(at now: Date = .now) -> Bool {
        guard updater != nil, !settings.skipsUpdateChecks, updates.stage == .idle, updates.available == nil else {
            return false
        }
        guard !settings.hasWaitingUpdate, let last = settings.lastUpdateCheck else {
            return true
        }
        return abs(now.timeIntervalSince(last)) >= Self.updateInterval
    }

    func watchForUpdates() async {
        while updater != nil, !Task.isCancelled {
            if isUpdateCheckDue() {
                try? await findUpdate()
            }
            try? await Task.sleep(for: Self.updateWatchInterval)
        }
    }

    func checkForUpdates() async {
        do {
            try await findUpdate()
        } catch {
            report(error)
        }
    }

    func setChecksForUpdates(_ isOn: Bool) {
        settings.skipsUpdateChecks = !isOn
        save(settings, named: AppSettings.name)
    }

    func installUpdate() async {
        guard let updater, let update = updates.available, updates.stage == .idle else {
            return
        }
        guard !isBusy else {
            problem = Self.busyMessage
            return
        }
        updates.stage = .installing
        defer { updates.stage = .idle }
        do {
            try await updater.install(update)
            updates.isShowingDetails = false
            try await updater.restart(updater.app)
        } catch {
            report(error)
        }
    }

    private var isBusy: Bool {
        activities.values.contains(where: \.isActive) || !activeEpicGames.isEmpty || installProgress != nil
            || runtimeInstall != nil || isImportingD3DMetal
    }

    private func findUpdate() async throws {
        guard let updater, updates.stage == .idle else {
            return
        }
        updates.stage = .checking
        defer { updates.stage = .idle }
        updates.available = try await updater.newest()
        settings.lastUpdateCheck = .now
        settings.hasWaitingUpdate = updates.available != nil
        save(settings, named: AppSettings.name)
    }
}
