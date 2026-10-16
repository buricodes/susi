import AppKit
import RuntimeKit
import SwiftUI
import UniformTypeIdentifiers

struct GetRuntimeSection: View {
    static let explanation =
        "Susi checks every runtime file against the fingerprint it knows before installing it. "
        + "Runtimes are installed in Susi's own folder and never change anything else on your Mac."

    @Environment(AppModel.self) private var model

    var body: some View {
        Section("Get Wine") {
            ForEach(model.runtimeReleases) { release in
                row(for: release)
            }
            if let progress = model.runtimeInstall {
                status(of: progress)
            }
            Text(
                model.runtimeReleases.isEmpty
                    ? "No runtime downloads are listed in this build of Susi." : Self.explanation
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private func row(for release: RuntimeRelease) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(release.name).font(.headline)
                Text("Wine \(release.wineVersion), \(release.bytes.formatted(.byteCount(style: .file)))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if model.isInstalled(release) {
                Label("Installed", systemImage: "checkmark.circle").font(.caption)
            } else {
                if release.address != nil {
                    Button("Download") { model.downloadRuntime(release) }
                }
                Button("Install from File…") { chooseFile(for: release) }
            }
        }
        .disabled(model.isInstallingRuntime)
    }

    @ViewBuilder
    private func status(of progress: RuntimeInstallProgress) -> some View {
        switch progress.stage {
        case .downloading:
            ProgressView("Downloading \(progress.release.name)…")
        case .installing:
            ProgressView("Checking and installing \(progress.release.name)…")
        case .failed(let message):
            Label(message, systemImage: "xmark.octagon")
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
