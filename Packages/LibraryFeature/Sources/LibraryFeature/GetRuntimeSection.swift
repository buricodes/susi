import AppKit
import RuntimeKit
import SwiftUI
import UniformTypeIdentifiers

struct OfferedRuntimes: View {
    static let explanation =
        "Every runtime file is checked against a known fingerprint and installed only in Susi’s own folder."

    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(model.runtimeReleases) { release in
                GlassDivider()
                row(for: release)
            }
            if model.runtimeReleases.isEmpty {
                Text("No runtime downloads are listed in this build of Susi.").foregroundStyle(Glass.muted)
            }
            if case .failed(let message) = model.runtimeInstall?.stage {
                GlassNotice(tone: .error) { Text(message) }
            }
            HStack(spacing: 8) {
                GlassIconView(.lock)
                Text(Self.explanation).foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func row(for release: RuntimeRelease) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(release.name).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                Text("Wine \(release.wineVersion), \(release.bytes.formatted(.byteCount(style: .file)))")
                    .foregroundStyle(Glass.muted).monospacedDigit().lineLimit(1)
            }
            Spacer(minLength: 12)
            action(for: release).fixedSize()
        }
    }

    @ViewBuilder
    private func action(for release: RuntimeRelease) -> some View {
        if model.isInstalled(release) {
            HStack(spacing: 6) {
                GlassIconView(GlassIcon.done.sized(12))
                Text("Installed")
            }
        } else if let progress = model.runtimeInstall, progress.release == release, model.isInstallingRuntime {
            VStack(alignment: .leading, spacing: 2) {
                Text(progress.stage == .downloading ? "Downloading…" : "Checking and installing…").font(Glass.small)
                StripedProgress().frame(width: 160)
            }
        } else {
            HStack(spacing: 6) {
                if release.address != nil {
                    Button("Download") { model.downloadRuntime(release) }
                }
                Button("Install from File…") { chooseFile(for: release) }
            }
            .buttonStyle(GlassButtonStyle(height: 32))
            .disabled(model.isInstallingRuntime)
        }
    }

    private func chooseFile(for release: RuntimeRelease) {
        let panel = NSOpenPanel()
        panel.message = "Choose \(release.archiveName)"
        panel.allowedContentTypes = [UTType(filenameExtension: "xz") ?? .data]
        guard panel.runModal() == .OK, let file = panel.url else {
            return
        }
        model.installRuntime(release, from: file)
    }
}
