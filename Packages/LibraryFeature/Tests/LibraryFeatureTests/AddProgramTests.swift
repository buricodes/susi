import CoreModels
import Foundation
import LaunchKit
import Testing

@testable import LibraryFeature

@MainActor
struct AddProgramTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "AddProgram-\(UUID().uuidString)")
    private let file = URL(filePath: "/Downloads/editor-setup.exe")

    private var model: AppModel {
        AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: root, userName: "testuser"))
    }

    @Test func startsOnThePageOfItsKind() {
        let navigator = Navigator()
        navigator.startAdding(.app)
        #expect(navigator.section == .apps)
        #expect(navigator.adding == nil)
        navigator.startAdding(.game)
        #expect(navigator.section == .developer)
        #expect(navigator.adding == AddingProgram(kind: .game))
    }

    @Test func takesOnlyWindowsProgramsAndOnlyWhileAdding() {
        let navigator = Navigator()
        #expect(!navigator.choose(file))
        navigator.startAdding(.app)
        #expect(!navigator.choose(URL(filePath: "/Downloads/photo.jpg")))
        #expect(navigator.choose(file))
        #expect(navigator.adding?.file == file)
    }

    @Test func takesNoFileOnAnAppsOwnPage() {
        let navigator = Navigator()
        navigator.open(GameID("editor"), kind: .app)
        #expect(!navigator.choose(file))
    }

    @Test func choosingAnotherAppReturnsToTheAppsPage() {
        let navigator = Navigator()
        navigator.show(.apps)
        #expect(navigator.choose(file))
        navigator.startAdding(.app)
        #expect(navigator.section == .apps)
        #expect(navigator.adding == nil)
    }

    @Test func describesAnAppOnItsCard() {
        #expect(AppCardText.detail(bytes: nil, lastOpened: nil) == "Not opened yet")
        #expect(AppCardText.detail(bytes: 1_000_000, lastOpened: nil).hasSuffix(", not opened yet"))
        #expect(AppCardText.detail(bytes: 1_000_000, lastOpened: .now).hasPrefix("Opened "))
    }

    @Test func leavingThePageForgetsTheFile() {
        let navigator = Navigator()
        navigator.startAdding(.app)
        navigator.choose(file)
        navigator.show(.library)
        #expect(navigator.adding == nil)
    }

    @Test func offersAnotherOnlyRightAfterAdding() {
        let navigator = Navigator()
        navigator.openAdded(GameID("editor"), kind: .app)
        #expect(navigator.justAdded == GameID("editor"))
        navigator.open(GameID("editor"), kind: .app)
        #expect(navigator.justAdded == nil)
    }

    @Test func listsProgramsInDownloads() async throws {
        #expect(await model.downloadedPrograms().isEmpty)
        let downloads = root.appending(path: "Downloads")
        try FileManager.default.createDirectory(at: downloads, withIntermediateDirectories: true)
        try Data().write(to: downloads.appending(path: "editor-setup.exe"))
        #expect(await model.downloadedPrograms().map(\.name) == ["Editor"])
    }

    @Test func knowsAnAppThatWasNeverOpened() async {
        #expect(await model.lastOpened(GameID("editor")) == nil)
    }

    @Test func showsTheInstallerInItsPage() {
        let model = model
        model.installGame(installer: file, displayName: "Editor", kind: .app)
        #expect(model.installProgress?.installer == file)
    }

    @Test(arguments: [
        (AppModel.InstallProgress.Stage.settingUp, ["Working", "Next", "Next"]),
        (.installing, ["Ready", "Waiting for the installer", "Next"]),
        (.choosingProgram(candidates: [], driveC: URL(filePath: "/c")), ["Ready", "Done", "Your choice"]),
        (.failed(message: "No"), []),
    ])
    func describesEachStage(stage: AppModel.InstallProgress.Stage, states: [String]) {
        #expect(InstallStatus.all(at: stage, kind: .app).map(\.state) == states)
    }

    @Test func theLoosePaneMovesUpAndLeftIntoItsPlace() {
        #expect(WindowArtShape.closingOffset.width < 0)
        #expect(WindowArtShape.closingOffset.height < 0)
    }
}
