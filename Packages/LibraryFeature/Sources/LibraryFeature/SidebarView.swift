import AppKit
import CoreModels
import SwiftUI

struct SidebarView: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Color.clear.frame(height: 18).contentShape(Rectangle()).gesture(WindowDragGesture())
            header
            VStack(spacing: 2) {
                row(.library, icon: .library, count: model.entries.count)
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
        .padding(EdgeInsets(top: 4, leading: 12, bottom: 12, trailing: 12))
        .frame(maxHeight: .infinity, alignment: .top)
        .glassSurface()
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 1) {
                Text("Susi").font(Glass.heading(20))
                Text("Windows games on your Mac").font(.system(size: 11)).foregroundStyle(Glass.muted)
            }
        }
        .padding(.horizontal, 6)
    }

    private var active: [LibraryEntry] {
        model.entries.filter { [.running, .busy].contains(model.activity(of: $0.id).kind) }
    }

    private var summary: some View {
        VStack(spacing: 8) {
            summaryRow("Default Wine", model.defaultRuntimeName ?? "None")
            summaryRow("D3DMetal", model.hasD3DMetal ? "Imported" : "Not imported")
            summaryRow(
                "Games", active.isEmpty ? "\(model.entries.count)" : "\(model.entries.count) · \(active.count) active")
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
            navigator.show(section)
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
            .background(
                isSelected ? Glass.selected : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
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
        VStack(alignment: .leading, spacing: 6) {
            SidebarHeading(title: "Stores")
            store("Steam", letter: "S", tint: 0x1B2838, isSetUp: model.hasSteam, client: .steam)
            store("Epic Games", letter: "E", tint: 0x2A2A2E, isSetUp: model.hasEpicGamesLauncher, client: .epic)
            store("Rockstar", letter: "R", tint: 0x3A2A10, isSetUp: model.hasRockstarLauncher, client: .rockstar)
        }
    }

    private func store(
        _ name: String, letter: String, tint: UInt32, isSetUp: Bool, client: ClientSetupDialog.Client
    ) -> some View {
        HStack(spacing: 12) {
            Text(letter).font(.system(size: 11, weight: .bold))
                .frame(width: 22, height: 22)
                .background(Color(hex: tint), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            Text(name).font(.system(size: 14, weight: .medium))
            Spacer()
            if isSetUp {
                Label("Set up", systemImage: "checkmark").font(.system(size: 12))
                    .foregroundStyle(Glass.colour(of: .running))
            } else {
                Button("Set Up") { navigator.dialog = .setUp(client) }
                    .buttonStyle(GlassButtonStyle(height: 24))
                    .font(.system(size: 12))
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 36)
    }
}

private struct ActiveGameRow: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry

    var body: some View {
        let activity = model.activity(of: entry.id)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                CoverArt(entry: entry, showsName: false).frame(width: 34, height: 34).glassOutline(cornerRadius: 9)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.displayName).font(Glass.bold).lineLimit(1)
                    HStack(spacing: 6) {
                        StatusDot(kind: activity.kind)
                        Text(activity.title).lineLimit(1)
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(Glass.colour(of: activity.kind))
                }
            }
            if activity.kind == .busy {
                StripedProgress(height: 4)
            } else {
                HStack(spacing: 6) {
                    Button("Open") { navigator.open(entry.id) }.buttonStyle(GlassButtonStyle(height: 28))
                    Button("Stop") { model.stop(entry.id) }.buttonStyle(GlassButtonStyle(height: 28))
                        .disabled(activity != .running)
                }
                .font(.system(size: 12))
            }
        }
        .padding(10)
        .glassInset(fill: Glass.colour(of: activity.kind).opacity(0.08), cornerRadius: 14)
    }
}
