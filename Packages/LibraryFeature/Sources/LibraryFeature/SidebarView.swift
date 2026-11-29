import AppKit
import CoreModels
import LaunchKit
import SwiftUI

struct SidebarView: View {
    static let windowButtonsNotch = CGSize(width: 84, height: 40)

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @Namespace private var selection

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            header
            VStack(spacing: 2) {
                row(.library, icon: .library, count: gameCount)
                row(.installed, icon: .play, count: LibraryItem.installed(model.entries, epic: model.epicGames).count)
                row(.developer, icon: .program, count: LibraryItem.developer(model.entries).count)
                row(.runtimes, icon: .chip, count: model.runtimeStatuses.count)
                row(.diagnostics, icon: .diagnostics, count: model.lastLaunches.count)
                row(.preferences, icon: .gear, count: nil)
            }
            StoresSection()
            if !active.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    SidebarHeading(title: "Active now")
                    ForEach(active) { ActiveGameRow(entry: $0) }
                }
            }
            Spacer(minLength: 0)
            summary
        }
        .padding(EdgeInsets(top: 0, leading: 12, bottom: 12, trailing: 12))
        .frame(maxHeight: .infinity, alignment: .top)
        .glassSurface(in: NotchedRectangle(notch: Self.windowButtonsNotch))
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(width: 26, height: 26)
            VStack(alignment: .leading, spacing: 0) {
                Text("Susi").font(Glass.heading(15))
                Text("Windows games on your Mac").font(.system(size: 9.5)).foregroundStyle(Glass.muted).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.leading, Self.windowButtonsNotch.width - 4)
        .frame(height: Self.windowButtonsNotch.height + 6)
        .contentShape(Rectangle())
        .gesture(WindowDragGesture())
    }

    private var gameCount: Int {
        LibraryItem.games(model.entries, notInstalled: model.uninstalledSteamGames, epic: model.epicGames).count
    }

    private var active: [LibraryEntry] {
        model.entries.filter {
            !ClientSetup.isClient($0.id) && [.running, .busy].contains(model.activity(of: $0.id).kind)
        }
    }

    private var summary: some View {
        VStack(spacing: 8) {
            summaryRow("Default Wine", model.defaultRuntimeName ?? "None")
            summaryRow("D3DMetal", model.hasD3DMetal ? "Imported" : "Not imported")
            summaryRow(
                "Games", active.isEmpty ? "\(gameCount)" : "\(gameCount) · \(active.count) active")
        }
        .font(.system(size: 12))
        .padding(12)
        .background(Color.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func summaryRow(_ name: String, _ value: String) -> some View {
        HStack {
            Text(name).foregroundStyle(Glass.muted)
            Spacer()
            Text(value).lineLimit(1)
        }
    }

    private func row(_ section: Navigator.Section, icon: GlassIcon, count: Int?) -> some View {
        let isSelected = navigator.section == section
        return Button {
            withAnimation(Glass.motion) { navigator.show(section) }
        } label: {
            HStack(spacing: 12) {
                GlassIconView(icon.sized(17))
                Text(section.title).font(.system(size: 14, weight: .medium))
                Spacer()
                if let count {
                    Text("\(count)").font(.system(size: 12)).foregroundStyle(Glass.muted).monospacedDigit()
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .foregroundStyle(isSelected ? Glass.ink : Glass.ink.opacity(0.8))
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Glass.selected)
                        .matchedGeometryEffect(id: "selection", in: selection)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct SidebarHeading: View {
    let title: String

    var body: some View {
        Text(title.uppercased()).font(.system(size: 11, weight: .semibold)).tracking(0.8)
            .foregroundStyle(Glass.muted).padding(.horizontal, 12)
    }
}

private struct StoresSection: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SidebarHeading(title: "Stores")
            VStack(spacing: 4) {
                store(.steam, isSetUp: model.hasSteam, client: .steam)
                store(.epic, isSetUp: model.hasEpicGamesLauncher, client: .epic)
                store(.rockstar, isSetUp: model.hasRockstarLauncher, client: .rockstar)
            }
            .padding(4)
            .glassInset(fill: Color.black.opacity(0.18), cornerRadius: 16)
        }
    }

    @ViewBuilder
    private func store(_ store: LibraryStore, isSetUp: Bool, client: ClientSetupDialog.Client) -> some View {
        if isSetUp {
            StoreTile(store: store, detail: detail(of: store)) {
                navigator.show(.library)
                navigator.open(store.launcher)
            }
        } else {
            StoreTile(store: store, detail: "Not set up") {
                navigator.dialog = .setUp(client)
            }
        }
    }

    private func detail(of store: LibraryStore) -> String {
        let activity = model.activity(of: store.launcher)
        if activity.isActive {
            return activity.title
        }
        switch store {
        case .steam:
            let count = model.entries.filter { $0.steamAppID != nil }.count + model.uninstalledSteamGames.count
            return count == 1 ? "1 game" : "\(count) games"
        case .epic:
            return model.epicGames.count == 1 ? "1 game" : "\(model.epicGames.count) games"
        case .rockstar:
            return "Launcher for Rockstar games"
        }
    }
}

private struct StoreTile: View {
    @Environment(AppModel.self) private var model
    @State private var isHovered = false
    let store: LibraryStore
    let detail: String
    let action: () -> Void

    var body: some View {
        let isSetUp = model.entries.contains { $0.id == store.launcher }
        let activity = model.activity(of: store.launcher)
        Button(action: action) {
            HStack(spacing: 11) {
                StoreMark(store: store, size: 22)
                    .frame(width: 34, height: 34)
                    .background(Glass.raised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(alignment: .bottomTrailing) {
                        if activity.isActive {
                            StatusDot(kind: activity.kind).padding(2)
                                .background(Glass.window, in: Circle()).offset(x: 3, y: 3)
                        }
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.title).font(.system(size: 13.5, weight: .semibold))
                    Text(detail).font(.system(size: 11))
                        .foregroundStyle(activity.isActive ? Glass.colour(of: activity.kind) : Glass.muted)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                if isSetUp {
                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Glass.faint)
                } else {
                    Text("Set Up").font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Glass.primaryText)
                        .padding(.horizontal, 10).frame(height: 24)
                        .background(Glass.primaryFill, in: Capsule())
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background(isHovered ? Glass.selected : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(isSetUp ? "Open \(store.title)" : "Set up \(store.title)")
    }
}

private struct ActiveGameRow: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var isHovered = false
    let entry: LibraryEntry

    var body: some View {
        let activity = model.activity(of: entry.id)
        HStack(spacing: 11) {
            Button {
                navigator.open(entry.id)
            } label: {
                HStack(spacing: 11) {
                    CoverArt(entry: entry, showsName: false).frame(width: 34, height: 34)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.displayName).font(.system(size: 13.5, weight: .semibold)).lineLimit(1)
                        if activity.kind == .busy {
                            StripedProgress(height: 3)
                        } else {
                            HStack(spacing: 5) {
                                StatusDot(kind: activity.kind)
                                Text(activity.title).lineLimit(1)
                            }
                            .font(.system(size: 11))
                            .foregroundStyle(Glass.colour(of: activity.kind))
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(activity.kind == .busy ? activity.title : "Open \(entry.displayName)")
            if activity == .running {
                Button {
                    model.stop(entry.id)
                } label: {
                    Image(systemName: "stop.fill").font(.system(size: 10, weight: .bold))
                        .frame(width: 26, height: 26)
                        .background(isHovered ? Glass.selected : Glass.raised, in: Circle())
                }
                .buttonStyle(.plain)
                .help("Stop \(entry.displayName)")
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .background(
            isHovered ? Glass.selected : Glass.colour(of: activity.kind).opacity(0.07),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        .onHover { isHovered = $0 }
        .animation(Glass.motion, value: activity.kind)
    }
}
