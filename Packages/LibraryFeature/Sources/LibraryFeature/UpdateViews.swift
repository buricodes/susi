import AppKit
import SwiftUI
import UpdateKit

struct UpdateRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let update = model.updates.available {
            HStack(spacing: 12) {
                StatusDot(kind: .running, size: 8).frame(width: 17)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Susi \(update.version.description)").font(.system(size: 14, weight: .semibold))
                    Text("New version ready").font(.system(size: 12)).foregroundStyle(Glass.muted)
                }
                .lineLimit(1)
                Spacer(minLength: 0)
                Button("Update") { model.updates.isShowingDetails = true }
                    .buttonStyle(GlassButtonStyle(isPrimary: true, height: 26))
                    .accessibilityLabel("Update Susi")
            }
            .padding(.leading, 12)
            .padding(.trailing, 6)
            .frame(height: 48)
            .transition(.opacity)
        }
    }
}

struct UpdateDialog: View {
    @Environment(AppModel.self) private var model
    let update: AppUpdate

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 60, height: 60)
                .accessibilityHidden(true)
            Text("Susi \(update.version.description) is ready").font(Glass.heading(26)).padding(.top, 18)
            Text("You have \(model.currentVersion ?? "an older version"). Your games and settings stay as they are.")
                .foregroundStyle(Glass.muted)
                .padding(.top, 5)
            if !update.notes.isEmpty {
                notes.padding(.top, 20)
            }
            actions
                .frame(height: 44)
                .padding(.top, 24)
            if let page = ReleaseSource.releasesPage {
                Link("Everything that changed", destination: page)
                    .foregroundStyle(Glass.muted)
                    .padding(.top, 10)
            }
        }
        .font(.system(size: 14))
        .dialogSurface(title: "Susi update", width: 460)
    }

    private var notes: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 9) {
                ForEach(Array(update.notes.enumerated()), id: \.offset) { _, note in
                    HStack(alignment: .firstTextBaseline, spacing: 11) {
                        Text("•").foregroundStyle(Glass.muted).accessibilityHidden(true)
                        Text(note).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: 220)
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var actions: some View {
        if model.updates.stage == .installing {
            VStack(alignment: .leading, spacing: 9) {
                Text("Downloading and checking the update…").foregroundStyle(Glass.muted)
                StripedProgress(height: 5)
            }
        } else {
            HStack(spacing: 20) {
                Button("Update and Restart") { Task { await model.installUpdate() } }
                    .buttonStyle(GlassButtonStyle(isPrimary: true, height: 42))
                    .keyboardShortcut(.defaultAction)
                Button("Later") { model.updates.isShowingDetails = false }
                    .buttonStyle(QuietButtonStyle())
                    .keyboardShortcut(.cancelAction)
            }
        }
    }
}

struct UpdatePreferences: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let version = model.currentVersion {
            GlassPanel(title: "Updates", accessory: action) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        StatusDot(kind: model.updates.stage == .checking ? .busy : .running)
                        Text(status(of: version))
                        if let last = model.settings.lastUpdateCheck, model.updates.stage != .checking {
                            Text("Checked \(Self.describe(last))").foregroundStyle(Glass.muted)
                        }
                    }
                    GlassCheckbox(
                        isOn: Binding(
                            get: { !model.settings.skipsUpdateChecks }, set: { model.setChecksForUpdates($0) })
                    ) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Look for updates once a day").font(Glass.bold)
                            Text("Susi asks GitHub for the newest version. It never installs one without asking you.")
                                .font(Glass.small).foregroundStyle(Glass.muted)
                        }
                    }
                }
            }
        }
    }

    private var action: some View {
        let isWaiting = model.updates.available != nil
        return Button(isWaiting ? "Update…" : "Check Now") {
            if isWaiting {
                model.updates.isShowingDetails = true
            } else {
                Task { await model.checkForUpdates() }
            }
        }
        .buttonStyle(QuietButtonStyle())
        .disabled(model.updates.stage != .idle)
    }

    private func status(of version: String) -> String {
        if model.updates.stage == .checking {
            return "Checking…"
        }
        if let update = model.updates.available {
            return "Susi \(update.version.description) is ready. You have \(version)."
        }
        return model.settings.lastUpdateCheck == nil
            ? "You have Susi \(version)" : "Susi \(version) is the newest version"
    }

    private static func describe(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        formatter.formattingContext = .middleOfSentence
        return formatter.string(from: date)
    }
}
