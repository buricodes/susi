import CoreModels
import SwiftUI

struct SidebarView: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        VStack(spacing: 8) {
            RetroPanel(title: "Navigate") {
                VStack(spacing: 1) {
                    row(.library, icon: .library, count: model.entries.count)
                    row(.runtimes, icon: .chip, count: model.runtimeStatuses.count)
                    row(.diagnostics, icon: .diagnostics, count: model.lastLaunches.count)
                }
                .padding(4)
            }
            if showsFilters {
                RetroPanel(title: "Show") {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(LibraryQuery.Filter.allCases, id: \.self) { filter in
                            filterRow(filter)
                        }
                    }
                    .padding(EdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8))
                }
            }
            if !running.isEmpty {
                RetroPanel(title: "Running") {
                    VStack(spacing: 4) {
                        ForEach(running) { RunningRow(entry: $0) }
                    }
                    .padding(6)
                }
            }
            Spacer()
            Button {
                navigator.show(.preferences)
            } label: {
                HStack(spacing: 8) {
                    PixelIconView(.gear)
                    Text("Preferences")
                    Spacer()
                }
            }
            .buttonStyle(RetroButtonStyle(height: 30))
        }
    }

    private var showsFilters: Bool {
        navigator.section == .library && navigator.openGame == nil && !model.entries.isEmpty && !model.needsRuntime
    }

    private var running: [LibraryEntry] {
        model.entries.filter { [.running, .busy].contains(model.activity(of: $0.id).kind) }
    }

    private func row(_ section: Navigator.Section, icon: PixelIcon, count: Int) -> some View {
        let isSelected = navigator.section == section
        return Button {
            navigator.show(section)
        } label: {
            HStack(spacing: 8) {
                PixelIconView(icon)
                Text(section.title)
                Spacer()
                Text("\(count)").monospacedDigit()
            }
            .padding(.horizontal, 6)
            .frame(height: 26)
            .foregroundStyle(isSelected ? .white : Retro.ink)
            .background(isSelected ? Retro.teal : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func filterRow(_ filter: LibraryQuery.Filter) -> some View {
        let count = model.entries.filter {
            LibraryQuery.matches(filter, $0, kind: model.activity(of: $0.id).kind)
        }.count
        return HStack {
            RetroChoice(label: filter.title, isSelected: navigator.query.filter == filter) {
                navigator.query.filter = filter
            }
            Spacer()
            Text("\(count)").foregroundStyle(Retro.muted).monospacedDigit()
        }
        .frame(height: 24)
    }
}

private struct RunningRow: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry

    var body: some View {
        let activity = model.activity(of: entry.id)
        HStack(spacing: 8) {
            Button {
                navigator.open(entry.id)
            } label: {
                HStack(spacing: 8) {
                    CoverArt(entry: entry, showsName: false).frame(width: 24, height: 36).bevel(.thin)
                    VStack(alignment: .leading) {
                        Text(entry.displayName).font(Retro.bold).lineLimit(1)
                        Text(activity.title).foregroundStyle(Retro.muted).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button("Stop") { model.stop(entry.id) }
                .buttonStyle(RetroButtonStyle(height: 22))
                .disabled(activity != .running)
        }
    }
}
