import CoreModels
import LaunchKit
import SwiftUI

struct GamePage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry

    var body: some View {
        RetroPanel(title: entry.displayName, accessory: closeButton) {
            VStack(spacing: 0) {
                GameHeader(entry: entry)
                tabStrip
                ScrollView { tabContent.padding(12).frame(maxWidth: .infinity, alignment: .leading) }
                    .overlay(Rectangle().strokeBorder(Retro.disabled))
                    .padding([.horizontal, .bottom], 12)
            }
        }
    }

    private var closeButton: some View {
        Button {
            navigator.openGame = nil
        } label: {
            PixelIconView(.closeLight)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back to Games")
    }

    private var tabs: [Navigator.GameTab] {
        Navigator.GameTab.allCases.filter { tab in
            switch tab {
            case .graphics, .windows: entry.steamAppID == nil
            case .whatWorked: entry.id != SteamClient.gameID
            case .general, .files: true
            }
        }
    }

    private var currentTab: Navigator.GameTab {
        tabs.contains(navigator.tab) ? navigator.tab : .general
    }

    private var tabStrip: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(tabs, id: \.self) { tab in
                let isCurrent = tab == currentTab
                Button {
                    navigator.tab = tab
                } label: {
                    Text(tab.title).font(isCurrent ? Retro.bold : Retro.body)
                        .padding(
                            isCurrent
                                ? EdgeInsets(top: 5, leading: 14, bottom: 6, trailing: 14)
                                : EdgeInsets(top: 3, leading: 12, bottom: 4, trailing: 12)
                        )
                        .background(isCurrent ? Retro.panel : Retro.inactiveTab)
                        .overlay(Rectangle().strokeBorder(Retro.disabled))
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(isCurrent ? Retro.panel : .clear).frame(height: 1).padding(.horizontal, 1)
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .offset(y: 1)
                .zIndex(isCurrent ? 1 : 0)
                .accessibilityAddTraits(isCurrent ? .isSelected : [])
            }
            Spacer()
        }
        .padding(EdgeInsets(top: 10, leading: 12, bottom: 0, trailing: 12))
        .zIndex(1)
    }

    @ViewBuilder
    private var tabContent: some View {
        switch currentTab {
        case .general: GameGeneralTab(entry: entry)
        case .graphics: GameGraphicsTab(entry: entry)
        case .windows: GameWindowsTab(entry: entry)
        case .whatWorked: GameWorkedTab(entry: entry)
        case .files: GameFilesTab(entry: entry)
        }
    }
}

private struct GameHeader: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry

    var body: some View {
        let activity = model.activity(of: entry.id)
        let isBusy = activity.kind == .busy
        HStack(spacing: 12) {
            CoverArt(entry: entry, showsName: false, iconSize: 32).frame(width: 70, height: 108).bevel(.thin).padding(3)
                .bevelled(.raised)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayName).font(Retro.heading(24)).lineLimit(2)
                Text(subtitle).foregroundStyle(Retro.muted)
                HStack(spacing: 6) {
                    StatusDot(kind: activity.kind, size: 9)
                    Text(activity.title)
                }
                .font(Retro.bold)
                .padding(.top, 6)
            }
            Spacer()
            playButton(activity == .running).disabled(isBusy)
            if model.canTryAnotherSetup(entry.id) {
                Button("Try Another Setup") { model.tryAnotherSetup(for: entry.id) }
                    .buttonStyle(RetroButtonStyle(height: 32)).disabled(isBusy)
            }
            Button("Back to Games") { navigator.openGame = nil }.buttonStyle(RetroButtonStyle(height: 32))
        }
        .padding(.horizontal, 12)
        .frame(height: 132)
        .background { heroBackground.clipped() }
        .overlay(alignment: .bottom) { Rectangle().fill(Retro.disabled).frame(height: 1) }
    }

    private var heroBackground: some View {
        CoverArt(entry: entry, kind: .hero, showsName: false)
            .overlay(
                LinearGradient(
                    stops: [
                        .init(color: Retro.panel.opacity(0.97), location: 0),
                        .init(color: Retro.panel.opacity(0.88), location: 0.45),
                        .init(color: Retro.panel.opacity(0), location: 0.8),
                    ], startPoint: .leading, endPoint: .trailing))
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
            HStack(spacing: 8) {
                PixelIconView(isRunning ? .stop : .play)
                Text(isRunning ? "Stop" : "Play").font(.custom("Tahoma", size: 13).bold())
            }
            .padding(.horizontal, 8)
        }
        .buttonStyle(RetroButtonStyle(isPrimary: !isRunning, height: 32))
        .keyboardShortcut("r")
    }
}
