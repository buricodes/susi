import Foundation
import RuntimeKit

public struct RuntimeInstallProgress: Sendable, Equatable {
    public enum Stage: Sendable, Equatable {
        case downloading
        case installing
        case failed(message: String)
    }

    public let release: RuntimeRelease
    public var stage: Stage
}

extension AppModel {
    public var needsRuntime: Bool {
        hasCheckedRuntimes && !runtimeStatuses.contains { if case .healthy = $0.health { true } else { false } }
    }

    public var isInstallingRuntime: Bool {
        guard let runtimeInstall else {
            return false
        }
        if case .failed = runtimeInstall.stage {
            return false
        }
        return true
    }

    public func isInstalled(_ release: RuntimeRelease) -> Bool {
        runtimeStatuses.contains { $0.installation.standardizedFileURL.lastPathComponent == release.name }
    }

    public func downloadRuntime(_ release: RuntimeRelease) {
        guard !isInstallingRuntime, let address = release.address else {
            return
        }
        runtimeInstall = RuntimeInstallProgress(release: release, stage: .downloading)
        Task {
            let downloader = VerifiedDownloader(
                cacheFolder: environment.downloadsFolder, allowedHosts: RuntimeRelease.allowedHosts)
            do {
                let archive = try await downloader.file(at: address, sha256: release.sha256)
                await install(archive, as: release)
                try? FileManager.default.removeItem(at: archive)
            } catch {
                failRuntimeInstall(with: error)
            }
        }
    }

    public func installRuntime(_ release: RuntimeRelease, from archive: URL) {
        guard !isInstallingRuntime else {
            return
        }
        runtimeInstall = RuntimeInstallProgress(release: release, stage: .installing)
        Task { await install(archive, as: release) }
    }

    private func install(_ archive: URL, as release: RuntimeRelease) async {
        runtimeInstall = RuntimeInstallProgress(release: release, stage: .installing)
        do {
            let installed = try await RuntimeInstaller().install(archive, as: release, into: environment.runtimesFolder)
            let hadWorkingRuntime = !needsRuntime
            await refreshRuntimes()
            if !hadWorkingRuntime || settings.preferredRuntime == nil {
                preferRuntime(installed)
            }
            runtimeInstall = nil
        } catch {
            failRuntimeInstall(with: error)
        }
    }

    private func failRuntimeInstall(with error: any Error) {
        let message = (error as? RuntimeError).map(\.userMessage) ?? "\(error)"
        runtimeInstall?.stage = .failed(message: message)
    }
}
