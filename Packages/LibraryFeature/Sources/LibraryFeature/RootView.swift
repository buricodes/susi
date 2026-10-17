import CoreModels
import SwiftUI

public struct RootView: View {
    enum Section: String, CaseIterable, Identifiable {
        case library = "Library"
        case runtimes = "Runtimes"
        case diagnostics = "Diagnostics"

        var id: Self { self }

        var symbolName: String {
            switch self {
            case .library: "gamecontroller"
            case .runtimes: "shippingbox"
            case .diagnostics: "stethoscope"
            }
        }
    }

    @Environment(AppModel.self) private var model
    @State private var section: Section? = .library
    @State private var selectedGame: GameID?
    @State private var selectedRuntime: URL?

    public init() {}

    public var body: some View {
        NavigationSplitView {
            List(Section.allCases, selection: $section) { section in
                Label(section.rawValue, systemImage: section.symbolName)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180)
        } content: {
            switch section ?? .library {
            case .library: LibraryView(selection: $selectedGame) { section = .runtimes }
            case .runtimes: RuntimesView(selection: $selectedRuntime)
            case .diagnostics: DiagnosticsView(selection: $selectedGame)
            }
        } detail: {
            if section == .runtimes {
                RuntimeDetailView(installation: selectedRuntime)
            } else if let selectedGame, section == .diagnostics {
                LaunchLogView(game: selectedGame)
            } else if let selectedGame, section == .library {
                GameDetailView(game: selectedGame)
            } else {
                ContentUnavailableView("Nothing selected", systemImage: "sidebar.right")
            }
        }
        .task { await model.load() }
        .sheet(isPresented: Binding(get: { model.isShowingWelcome }, set: { if !$0 { model.finishWelcome() } })) {
            WelcomeView()
        }
        .alert("Something went wrong", isPresented: .constant(model.problem != nil)) {
            Button("OK") { model.dismissProblem() }
        } message: {
            Text(model.problem ?? "")
        }
    }
}
