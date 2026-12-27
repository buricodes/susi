import CoreModels
import LaunchKit
import SwiftUI

struct AppsPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        let apps = LibraryItem.apps(model.entries)
        let shown = LibraryQuery(sort: .name, text: navigator.query.text)
            .apply(to: apps) { model.activity(of: $0).kind }
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                AddProgramHero(kind: .app, showsBack: false)
                VStack(alignment: .leading, spacing: 24) {
                    if !apps.isEmpty {
                        yourApps(shown)
                    }
                    DownloadsGroup()
                }
                .padding(Glass.pageInsets.belowHero)
            }
        }
        .scrollIndicators(.hidden)
    }

    private func yourApps(_ shown: [LibraryItem]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            GlassDivider()
            HStack(spacing: 14) {
                Text("Your apps").font(Glass.heading(16))
                Spacer(minLength: 14)
                SearchField().frame(width: 210)
            }
            if shown.isEmpty {
                Text("No app has that name.").foregroundStyle(Glass.muted)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: AppCard.minimumWidth), spacing: 18)], spacing: 18) {
                ForEach(shown) { item in
                    if case .game(let entry) = item {
                        AppCard(entry: entry)
                    }
                }
            }
        }
    }
}

struct AppCard: View {
    static let minimumWidth: CGFloat = 300
    static let height: CGFloat = 176
    static let iconSize: CGFloat = 136
    static let cornerRadius: CGFloat = 22

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    let entry: LibraryEntry
    @State private var art = ProgramArt.loading
    @State private var installed: InstalledCopy?
    @State private var lastOpened: Date?
    @State private var isPointedAt = false

    var body: some View {
        let actions = GameActions(model: model, navigator: navigator)
        ZStack(alignment: .bottomLeading) {
            Button {
                navigator.open(entry.id, kind: .app)
            } label: {
                backdrop
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(entry.displayName), app page")
            VStack(alignment: .leading, spacing: 4) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.displayName).font(.system(size: 21, weight: .bold)).lineLimit(2)
                    Text(detail(actions.status(of: .game(entry)))).font(.system(size: 12))
                        .foregroundStyle(Glass.ink.opacity(0.86)).lineLimit(2)
                }
                .allowsHitTesting(false)
                MainActionButton(action: actions.mainAction(of: .game(entry)), height: 34).padding(.top, 8)
            }
            .padding(18)
            .padding(.trailing, Self.iconSize)
        }
        .frame(height: Self.height)
        .onHover { isPointedAt = $0 }
        .task(id: entry.executable) { art = ProgramArt(icon: await LoadedImages.programIcon(of: entry.executable)) }
        .task(id: entry.id) { installed = await model.installedCopy(of: entry) }
        .task(id: model.activity(of: entry.id)) { lastOpened = await model.lastOpened(entry.id) }
    }

    private var backdrop: some View {
        Color(hex: 0x1D2036)
            .overlay { colours }
            .overlay {
                LinearGradient(
                    colors: [.black.opacity(0.5), .clear], startPoint: .leading, endPoint: UnitPoint(x: 0.7, y: 0.5))
            }
            .overlay(alignment: .trailing) {
                picture.scaleEffect(isPointedAt && !reducesMotion ? 1.05 : 1)
                    .animation(.easeOut(duration: 0.2), value: isPointedAt)
            }
            .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
    }

    @ViewBuilder
    private var colours: some View {
        switch art {
        case .loading: Color.clear
        case .icon(let icon):
            GeometryReader { geometry in
                SoftGlowView(id: "program-\(entry.executable.path)") { icon }
                    .frame(width: geometry.size.width, height: geometry.size.width)
                    .blur(radius: 26)
                    .opacity(0.62)
                    .position(x: geometry.size.width * 0.7, y: geometry.size.height / 2)
            }
        case .pane: WindowGlow()
        }
    }

    @ViewBuilder
    private var picture: some View {
        switch art {
        case .loading: Color.clear
        case .icon(let icon):
            Image(nsImage: icon).resizable().interpolation(.high).scaledToFit()
                .frame(width: Self.iconSize, height: Self.iconSize)
                .shadow(color: .black.opacity(0.4), radius: 12, y: 8)
                .padding(.trailing, 16)
        case .pane(let mark):
            let scale = Self.iconSize / WindowArtShape.canvas.height
            WindowArt(isClosed: true, mark: mark).foregroundStyle(Color(hex: 0x2358E6))
                .scaleEffect(scale)
                .frame(width: WindowArtShape.canvas.width * scale, height: Self.iconSize)
                .padding(.trailing, 8)
        }
    }

    private func detail(_ status: (title: String, kind: GameActivity.Kind)) -> String {
        guard status.kind == .ready else {
            return status.title
        }
        return AppCardText.detail(bytes: installed?.bytes, lastOpened: lastOpened)
    }
}

enum AppCardText {
    static func detail(bytes: Int?, lastOpened: Date?) -> String {
        guard let lastOpened else {
            return bytes.map { "\($0.formatted(.byteCount(style: .file))), not opened yet" } ?? "Not opened yet"
        }
        return "Opened \(lastOpened.namedDay)"
    }
}
