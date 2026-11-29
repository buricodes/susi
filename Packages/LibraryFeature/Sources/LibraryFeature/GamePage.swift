import CoreModels
import LaunchKit
import SwiftUI

struct GamePage: View {
    let entry: LibraryEntry

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                GameBanner(entry: entry)
                GameStoreDetails(entry: entry)
                Text("Settings and technical details").font(Glass.heading(20)).padding(.top, 8)
                HStack(alignment: .top, spacing: 18) {
                    VStack(spacing: 18) {
                        GameGeneralTab(entry: entry)
                        if isWindowsGame {
                            GameGraphicsTab(entry: entry)
                            GameWindowsTab(entry: entry)
                        }
                    }
                    VStack(spacing: 18) {
                        if entry.id != SteamClient.gameID {
                            GameWorkedTab(entry: entry)
                        }
                        GameFilesTab(entry: entry)
                    }
                    .frame(width: 380)
                }
            }
            .padding(EdgeInsets(top: 22, leading: 14, bottom: 30, trailing: 30))
        }
        .scrollIndicators(.hidden)
    }

    private var isWindowsGame: Bool {
        entry.steamAppID == nil
    }
}

private struct GameBanner: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry

    var body: some View {
        let activity = model.activity(of: entry.id)
        let isBusy = activity.kind == .busy
        ZStack(alignment: .bottomLeading) {
            CoverArt(entry: entry, kind: .hero, showsName: false).frame(maxWidth: .infinity, maxHeight: .infinity)
            LinearGradient(
                stops: [
                    .init(color: Glass.window.opacity(0.92), location: 0),
                    .init(color: Glass.window.opacity(0.55), location: 0.45),
                    .init(color: Glass.window.opacity(0.1), location: 0.8),
                ], startPoint: .leading, endPoint: .trailing)
            VStack(alignment: .leading, spacing: 14) {
                StatusPill(kind: activity.kind, title: activity.title)
                Text(entry.displayName).font(.system(size: 44, weight: .bold)).lineLimit(2).minimumScaleFactor(0.6)
                Text(subtitle).foregroundStyle(Glass.ink.opacity(0.8))
                HStack(spacing: 10) {
                    if model.canTryAnotherSetup(entry.id) {
                        Button {
                            model.tryAnotherSetup(for: entry.id)
                        } label: {
                            Label("Try Another Setup", systemImage: GlassIcon.retry.symbol)
                        }
                        .buttonStyle(GlassButtonStyle(isPrimary: true, height: 44)).disabled(isBusy)
                    }
                    playButton(activity == .running)
                        .buttonStyle(GlassButtonStyle(isPrimary: !model.canTryAnotherSetup(entry.id), height: 44))
                        .disabled(isBusy)
                }
            }
            .padding(32)
            .frame(maxWidth: 620, alignment: .leading)
        }
        .overlay(alignment: .topLeading) {
            Button {
                navigator.openGame = nil
            } label: {
                Label(navigator.section.title, systemImage: GlassIcon.back.symbol)
            }
            .buttonStyle(GlassButtonStyle(height: 34))
            .padding(20)
            .keyboardShortcut(.cancelAction)
        }
        .frame(height: 320)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Glass.rule) }
    }

    private var subtitle: String {
        if entry.id == SteamClient.gameID {
            return "Steam client · its own Windows environment"
        }
        if let appID = entry.steamAppID {
            return "Steam game · App \(appID)"
        }
        return "Windows game · \(model.runtimeName(for: entry))"
    }

    private func playButton(_ isRunning: Bool) -> some View {
        Button {
            GameActions(model: model, navigator: navigator).playOrStop(entry.id)
        } label: {
            Label(isRunning ? "Stop" : "Play", systemImage: isRunning ? "stop.fill" : "play.fill")
        }
        .keyboardShortcut("r")
    }
}
