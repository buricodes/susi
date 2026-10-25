import CoreModels
import SwiftUI

struct LibraryPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        let shown = navigator.query.apply(to: model.entries) { model.activity(of: $0).kind }
        RetroPanel(title: "Games", accessory: Text("\(shown.count) OF \(model.entries.count)").monospacedDigit()) {
            Group {
                if let message = message(showing: shown) {
                    message.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if navigator.layout == .icons {
                    ScrollView { LibraryGrid(entries: shown) }
                } else {
                    LibraryList(entries: shown)
                }
            }
            .well()
            .padding(6)
        }
    }

    private func message(showing shown: [LibraryEntry]) -> LibraryMessage? {
        if model.needsRuntime {
            return LibraryMessage(
                title: "Wine needed", text: "Susi needs a Wine runtime to run games.", action: "Get Wine"
            ) {
                navigator.show(.runtimes)
            }
        }
        if model.entries.isEmpty {
            return LibraryMessage(
                title: "Games", text: "No games yet. Add a Windows game you already have installed.",
                action: "Add Game…"
            ) { navigator.dialog = .addGame }
        }
        guard shown.isEmpty else {
            return nil
        }
        let text = navigator.query.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return LibraryMessage(
            title: "No matches",
            text: text.isEmpty ? "No games match this filter." : "No games match “\(text)” with this filter.",
            action: "Clear Filters", isPrimary: false
        ) { navigator.query = LibraryQuery(sort: navigator.query.sort) }
    }
}

struct LibraryMessage: View {
    let title: String
    let text: String
    let action: String
    var isPrimary = true
    let perform: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text(title).font(Retro.bold).foregroundStyle(.white).padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 20, alignment: .leading).background(Retro.titleBlue)
            HStack(alignment: .top, spacing: 12) {
                PixelIconView(.information)
                Text(text).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(EdgeInsets(top: 16, leading: 12, bottom: 12, trailing: 12))
            HStack {
                Spacer()
                Button(action, action: perform).buttonStyle(RetroButtonStyle(isPrimary: isPrimary)).frame(minWidth: 76)
            }
            .padding([.horizontal, .bottom], 12)
        }
        .padding(3)
        .frame(width: 380)
        .bevelled(.raised)
    }
}

private struct LibraryGrid: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entries: [LibraryEntry]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 112), spacing: 12)], spacing: 16) {
            ForEach(entries) { entry in
                Button {
                    navigator.open(entry.id)
                } label: {
                    cell(entry)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
    }

    private func cell(_ entry: LibraryEntry) -> some View {
        let activity = model.activity(of: entry.id)
        return VStack(spacing: 6) {
            CoverArt(entry: entry)
                .aspectRatio(2 / 3, contentMode: .fit)
                .bevel(.thin)
                .overlay(alignment: .topTrailing) {
                    if LibraryQuery.isSteam(entry) {
                        Text("STEAM").font(.system(size: 9, weight: .bold)).tracking(0.4).foregroundStyle(
                            Retro.headerText
                        )
                        .padding(.horizontal, 4).frame(height: 14).background(Retro.ink).padding(4)
                    }
                }
                .padding(3)
                .bevelled(.raised)
            Text(entry.displayName).lineLimit(1).truncationMode(.tail)
            HStack(spacing: 4) {
                StatusDot(kind: activity.kind)
                Text(activity.title).lineLimit(1)
            }
            .font(Retro.small)
            .foregroundStyle(Retro.muted)
            .padding(.top, -4)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private struct LibraryList: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entries: [LibraryEntry]

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                Section {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                        Button {
                            navigator.open(entry.id)
                        } label: {
                            row(entry)
                        }
                        .buttonStyle(.plain)
                        .background(index.isMultiple(of: 2) ? .clear : Retro.stripe)
                    }
                } header: {
                    columns(
                        sortHeader("Name", sort: .name), sortHeader("Status", sort: .status),
                        RetroColumnHeader(title: "Store"),
                        RetroColumnHeader(title: "Graphics"), RetroColumnHeader(title: "Wine"), padding: 0)
                }
            }
        }
    }

    private func row(_ entry: LibraryEntry) -> some View {
        let activity = model.activity(of: entry.id)
        return columns(
            HStack(spacing: 6) {
                CoverArt(entry: entry, showsName: false).frame(width: 14, height: 20).bevel(.thin)
                Text(entry.displayName).lineLimit(1)
            },
            HStack(spacing: 5) {
                StatusDot(kind: activity.kind)
                Text(activity.title).lineLimit(1)
            },
            Text(LibraryQuery.isSteam(entry) ? "Steam" : "Other"),
            Text(model.graphicsName(for: entry)).lineLimit(1),
            Text(model.runtimeName(for: entry)).lineLimit(1)
        )
        .frame(height: 26)
        .contentShape(Rectangle())
    }

    private func sortHeader(_ title: String, sort: LibraryQuery.Sort) -> some View {
        Button {
            navigator.query.sort = sort
        } label: {
            RetroColumnHeader(title: navigator.query.sort == sort ? "\(title) ▾" : title)
        }
        .buttonStyle(.plain)
    }

    private func columns(
        _ name: some View, _ status: some View, _ store: some View, _ graphics: some View, _ wine: some View,
        padding: CGFloat = 6
    ) -> some View {
        HStack(spacing: 0) {
            name.padding(.horizontal, padding).frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            status.padding(.horizontal, padding).frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            store.padding(.horizontal, padding).frame(width: 80, alignment: .leading)
            graphics.padding(.horizontal, padding).frame(width: 160, alignment: .leading)
            wine.padding(.horizontal, padding).frame(width: 150, alignment: .leading)
        }
    }
}
