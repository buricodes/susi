import CoreModels
import SwiftUI

struct StoreBanner: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var isConfirmingClose = false
    let entry: LibraryEntry
    let store: LibraryStore

    var body: some View {
        let activity = model.activity(of: entry.id)
        let isBusy = activity == .running && model.isUsingLotsOfPower(store)
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: store.brand, startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(
                colors: [store.glow.opacity(0.55), .clear], center: .topTrailing, startRadius: 10, endRadius: 520)
            StoreMark(store: store, size: 132)
                .frame(width: 196, height: 196)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 44, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 44, style: .continuous).strokeBorder(.white.opacity(0.14)) }
                .shadow(color: .black.opacity(0.45), radius: 30, y: 18)
                .rotationEffect(.degrees(-6))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                .padding(.trailing, 56)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 14) {
                StatusPill(
                    kind: isBusy ? .busy : activity.kind,
                    title: isBusy ? "Running · using a lot of power" : activity.title)
                Text(store.title).font(.system(size: 48, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
                if let counts = model.gameCounts(of: store) {
                    HStack(spacing: 8) {
                        fact("\(counts.games)", counts.games == 1 ? "game" : "games")
                        fact("\(counts.installed)", "installed")
                        fact(model.runtimeName(for: entry), "Wine")
                    }
                } else {
                    Text("Rockstar games sign in through this launcher. It runs in its own Windows environment.")
                        .foregroundStyle(Glass.ink.opacity(0.8))
                }
                HStack(spacing: 10) {
                    if activity == .running {
                        Button {
                            if model.runningGames(of: store).isEmpty {
                                model.closeStore(store)
                            } else {
                                isConfirmingClose = true
                            }
                        } label: {
                            Label("Close \(store.title)", systemImage: "power")
                        }
                        .buttonStyle(GlassButtonStyle(isPrimary: true, height: 44))
                    } else {
                        Button {
                            model.play(entry.id)
                        } label: {
                            Label("Open \(store.title)", systemImage: "play.fill")
                        }
                        .buttonStyle(GlassButtonStyle(isPrimary: true, height: 44))
                        .disabled(activity.kind == .busy)
                        .keyboardShortcut("r")
                    }
                }
            }
            .padding(32)
            .frame(maxWidth: 560, alignment: .leading)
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
        .closeStoreConfirmation(store, isPresented: $isConfirmingClose)
    }

    private func fact(_ value: String, _ label: String) -> some View {
        HStack(spacing: 5) {
            Text(value).fontWeight(.semibold)
            Text(label).foregroundStyle(Glass.ink.opacity(0.7))
        }
        .font(.system(size: 13))
        .lineLimit(1)
        .padding(.horizontal, 12)
        .frame(height: 30)
        .background(.black.opacity(0.28), in: Capsule())
        .overlay { Capsule().strokeBorder(.white.opacity(0.12)) }
    }
}

extension LibraryStore {
    var brand: [Color] {
        switch self {
        case .steam: [Color(hex: 0x1B2838), Color(hex: 0x2A475E), Color(hex: 0x10161F)]
        case .epic: [Color(hex: 0x2A2A2E), Color(hex: 0x141416), Color(hex: 0x0A0A0B)]
        case .rockstar: [Color(hex: 0x5A3A06), Color(hex: 0x2A1A04), Color(hex: 0x0E0904)]
        }
    }

    var glow: Color {
        switch self {
        case .steam: Color(hex: 0x66C0F4)
        case .epic: Color(hex: 0x8A8A9A)
        case .rockstar: Color(hex: 0xFCAF17)
        }
    }
}

extension View {
    func closeStoreConfirmation(_ store: LibraryStore, isPresented: Binding<Bool>) -> some View {
        modifier(CloseStoreConfirmation(store: store, isPresented: isPresented))
    }
}

private struct CloseStoreConfirmation: ViewModifier {
    @Environment(AppModel.self) private var model
    let store: LibraryStore
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        content.confirmationDialog(
            "Close \(store.title) and its games?", isPresented: $isPresented, titleVisibility: .visible
        ) {
            Button("Close Everything", role: .destructive) { model.closeStore(store) }
        } message: {
            Text(
                "\(model.runningGames(of: store).formatted(.list(type: .and))) will close straight away. "
                    + "Anything not saved in the game is lost.")
        }
    }
}
