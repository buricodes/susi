import AppKit
import RuntimeKit
import SwiftUI
import UniformTypeIdentifiers

struct OfferedRuntimes: View {
    static let explanation =
        "Every runtime file is checked against a known fingerprint and installed only in Susi’s own folder."

    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    RetroColumnHeader(title: "Runtime")
                    RetroColumnHeader(title: "Wine version").frame(width: 110)
                    RetroColumnHeader(title: "Download").frame(width: 100)
                    RetroColumnHeader(title: "").frame(width: 240)
                }
                ForEach(model.runtimeReleases) { row(for: $0) }
                if model.runtimeReleases.isEmpty {
                    Text("No runtime downloads are listed in this build of Susi.").foregroundStyle(Retro.muted)
                        .padding(.horizontal, 6).padding(.vertical, 8).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .monospacedDigit()
            .well()
            .padding(6)
            if case .failed(let message) = model.runtimeInstall?.stage {
                RetroNotice(tone: .error) { Text(message) }.padding([.horizontal, .bottom], 6)
            }
            HStack(spacing: 6) {
                PixelIconView(.lock)
                Text(Self.explanation).foregroundStyle(Retro.muted)
            }
            .padding([.horizontal, .bottom], 8)
        }
    }

    private func row(for release: RuntimeRelease) -> some View {
        HStack(spacing: 0) {
            Text(release.name).font(Retro.bold).padding(.horizontal, 6).frame(maxWidth: .infinity, alignment: .leading)
            Text(release.wineVersion).padding(.horizontal, 6).frame(width: 110, alignment: .leading)
            Text(release.bytes.formatted(.byteCount(style: .file))).padding(.horizontal, 6).frame(
                width: 100, alignment: .leading)
            action(for: release).padding(.horizontal, 6).frame(width: 240, alignment: .leading)
        }
        .frame(minHeight: 32)
    }

    @ViewBuilder
    private func action(for release: RuntimeRelease) -> some View {
        if model.isInstalled(release) {
            HStack(spacing: 6) {
                PixelIconView(PixelIcon.done.sized(12))
                Text("Installed")
            }
        } else if let progress = model.runtimeInstall, progress.release == release, model.isInstallingRuntime {
            VStack(alignment: .leading, spacing: 2) {
                Text(progress.stage == .downloading ? "Downloading…" : "Checking and installing…").font(Retro.small)
                StripedProgress(height: 12)
            }
        } else {
            HStack(spacing: 6) {
                if release.address != nil {
                    Button("Download") { model.downloadRuntime(release) }
                }
                Button("Install from File…") { chooseFile(for: release) }
            }
            .buttonStyle(RetroButtonStyle(height: 22))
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
