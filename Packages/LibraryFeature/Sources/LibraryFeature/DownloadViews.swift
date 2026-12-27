import LaunchKit
import SwiftUI

struct DownloadBar: View {
    let fraction: Double
    var height: CGFloat = 5

    var body: some View {
        GeometryReader { geometry in
            Capsule().fill(Glass.ink).frame(width: geometry.size.width * min(max(fraction, 0), 1))
        }
        .frame(height: height)
        .background(Glass.ink.opacity(0.2), in: Capsule())
        .clipShape(Capsule())
        .animation(.easeOut(duration: 0.6), value: fraction)
        .accessibilityHidden(true)
    }
}

struct DownloadingItem: Identifiable {
    let item: LibraryItem
    let download: StoreDownload

    var id: Int { download.id }

    static func all(_ downloads: [StoreDownload], in items: [LibraryItem]) -> [DownloadingItem] {
        downloads.compactMap { download in
            items.first { $0.steamAppID == download.appID }.map { DownloadingItem(item: $0, download: download) }
        }
    }
}

struct DownloadsSection: View {
    let rows: [DownloadingItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Downloading").font(Glass.heading(19))
            ForEach(rows) { DownloadRow(row: $0) }
        }
        .padding(.vertical, 8)
    }
}

private struct DownloadRow: View {
    static let pictureSize = CGSize(width: 112, height: 63)

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let row: DownloadingItem

    var body: some View {
        HStack(spacing: 18) {
            Button {
                navigator.open(row.item)
            } label: {
                ItemPicture(item: row.item, kind: .wide, showsName: false)
                    .frame(width: Self.pictureSize.width, height: Self.pictureSize.height)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open \(row.item.name)")
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    StoreMark(store: .steam, size: 16)
                    Text(row.item.name).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                }
                if let fraction = row.download.fraction {
                    DownloadBar(fraction: fraction)
                }
                Text(row.download.detail).font(Glass.body).monospacedDigit().foregroundStyle(Glass.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            button
        }
        .padding(.vertical, 9)
    }

    @ViewBuilder
    private var button: some View {
        switch row.download.stage {
        case .openingSteam:
            ProgressView().controlSize(.small)
        case .waitingForAnswer:
            Button("Show Steam") { model.showInSteam(row.download) }
                .buttonStyle(GlassButtonStyle(isPrimary: true, height: 38))
        case .followed:
            Button("Open Steam") { model.showInSteam(row.download) }.buttonStyle(QuietButtonStyle())
        }
    }
}

struct SidebarDownload: View {
    static let pictureSize: CGFloat = 28

    @Environment(Navigator.self) private var navigator
    @State private var isHovered = false
    let row: DownloadingItem

    var body: some View {
        Button {
            navigator.show(.library)
            navigator.open(row.item)
        } label: {
            HStack(spacing: 12) {
                ItemPicture(item: row.item, kind: .cover, showsName: false)
                    .frame(width: Self.pictureSize, height: Self.pictureSize)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(row.item.name).font(.system(size: 14, weight: .medium)).lineLimit(1)
                        Spacer(minLength: 0)
                        if let percentage = row.download.percentage {
                            Text(percentage).font(Glass.body).monospacedDigit().foregroundStyle(Glass.muted)
                        }
                    }
                    if let fraction = row.download.fraction {
                        DownloadBar(fraction: fraction, height: 3)
                    } else {
                        Text(row.download.title).font(.system(size: 11)).foregroundStyle(Glass.muted).lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(isHovered ? Glass.selected : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onHover { isHovered = $0 }
        .help(row.download.detail)
        .accessibilityLabel("\(row.item.name), \(row.download.title)")
    }
}
