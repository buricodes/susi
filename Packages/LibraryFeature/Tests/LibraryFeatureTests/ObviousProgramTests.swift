import Foundation
import Testing

@testable import LibraryFeature

@MainActor
struct ObviousProgramTests {
    private func choice(_ names: [String], named displayName: String) -> String? {
        AppModel.obviousProgram(among: names.map { URL(filePath: "/apps/\($0)") }, named: displayName)?
            .lastPathComponent
    }

    @Test func picksTheProgramNamedLikeTheApp() {
        #expect(choice(["ffmpeg.exe", "krita.exe", "kritarunner.exe"], named: "Krita") == "krita.exe")
        #expect(choice(["paintdotnet.exe", "updater.exe"], named: "Paint DotNet") == "paintdotnet.exe")
    }

    @Test func picksTheOnlyProgramWhateverItsName() {
        #expect(choice(["start.exe"], named: "Krita") == "start.exe")
    }

    @Test func asksWhenNothingOrMoreThanOneMatches() {
        #expect(choice(["ffmpeg.exe", "runner.exe"], named: "Krita") == nil)
        #expect(choice(["x86/krita.exe", "x64/krita.exe"], named: "Krita") == nil)
        #expect(choice(["ffmpeg.exe", "runner.exe"], named: "") == nil)
    }
}
