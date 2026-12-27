import Foundation
import ProfileKit
import Testing

struct ProfileRuleTests {
    private func expectInvalid(_ value: Any, at path: [String], field: String? = nil) {
        let expectedField = field ?? path.joined(separator: ".")
        #expect {
            try ProfileSamples.validate(ProfileSamples.setting(value, at: path))
        } throws: { error in
            guard case .invalidValue(let reported, _) = error as? ProfileValidationError else {
                return false
            }
            return reported == expectedField
        }
    }

    @Test(arguments: ["Bad_ID", "ab", String(repeating: "a", count: 65), "game id"])
    func rejectsBadProfileIdentifiers(identifier: String) {
        expectInvalid(identifier, at: ["profileId"])
    }

    @Test(arguments: ["", String(repeating: "x", count: 121), "Game\u{0007}Bell", "Line\nBreak"])
    func rejectsBadDisplayNames(name: String) {
        expectInvalid(name, at: ["displayName"])
    }

    @Test func rejectsNegativeSteamAppIDs() {
        expectInvalid(-1, at: ["identifiers", "steamAppId"])
    }

    @Test func rejectsMalformedHashes() {
        expectInvalid(
            ["not-a-hash"], at: ["identifiers", "executableSHA256"], field: "identifiers.executableSHA256[0]")
    }

    @Test(arguments: [
        "/bin/sh.exe", "../outside.exe", "Game/../../escape.exe", #"Game\Win64\Game.exe"#, "C:/Windows/evil.exe",
        "Game//Game.exe", "./Game.exe", "Game/Game.sh", "",
    ])
    func rejectsUnsafeExecutablePaths(path: String) {
        expectInvalid(path, at: ["installation", "executableRelativePath"])
    }

    @Test func rejectsUnsupportedRuntimes() {
        expectInvalid("evil-runtime", at: ["runtime", "runtimeId"])
    }

    @Test func rejectsMalformedVersions() {
        expectInvalid("11.0; rm -rf ~", at: ["runtime", "minimumVersion"], field: "runtime")
    }

    @Test func rejectsDependenciesOutsideTheAllowlist() {
        expectInvalid(["dotnet48"], at: ["dependencies"])
    }

    @Test func rejectsTooManyArguments() {
        expectInvalid(Array(repeating: "-x", count: 33), at: ["launch", "arguments"])
    }

    @Test(arguments: ["bad\0argument", String(repeating: "a", count: 257)])
    func rejectsUnsafeArguments(argument: String) {
        expectInvalid([argument], at: ["launch", "arguments"], field: "launch.arguments[0]")
    }

    @Test(arguments: ["DYLD_INSERT_LIBRARIES", "WINEDLLPATH", "PATH"])
    func rejectsEnvironmentVariablesOutsideTheAllowlist(name: String) {
        expectInvalid([name: "1"], at: ["launch", "environment"], field: "launch.environment.\(name)")
    }

    @Test func rejectsOverlongEnvironmentValues() {
        expectInvalid(
            ["WINEESYNC": String(repeating: "1", count: 257)], at: ["launch", "environment"],
            field: "launch.environment.WINEESYNC")
    }

    @Test func rejectsDLLOverridesOutsideTheAllowlist() {
        expectInvalid(["kernel32": "native"], at: ["launch", "dllOverrides"], field: "launch.dllOverrides.kernel32")
    }

    @Test func rejectsVerifiedWithoutCheckingTestRecords() {
        expectInvalid("verified", at: ["compatibility", "status"])
    }

    @Test func requiresTestedConfigurationsUnlessUntested() {
        expectInvalid([[String: Any]](), at: ["compatibility", "testedConfigurations"])
    }

    @Test func acceptsUntestedProfilesWithoutTestedConfigurations() throws {
        let untested = ProfileSamples.setting(
            nil, at: ["compatibility", "testedConfigurations"],
            in: ProfileSamples.setting("untested", at: ["compatibility", "status"]))
        #expect(try ProfileSamples.validate(untested).document.compatibility.status == .untested)
    }

    @Test func acceptsOnlyAllowlistedWorkarounds() throws {
        expectInvalid(["run-script"], at: ["compatibility", "workarounds"])
        let profile = ProfileSamples.setting(["rdr2-direct3d12"], at: ["compatibility", "workarounds"])
        #expect(try ProfileSamples.validate(profile).workarounds == [.rdr2Direct3D12])
    }

    @Test func acceptsProgramGraphicsOverrides() throws {
        let profile = ProfileSamples.setting(["launcher.exe": "wined3d"], at: ["graphics", "programOverrides"])
        #expect(try ProfileSamples.validate(profile).document.graphics.programOverrides == ["launcher.exe": .wined3d])
    }

    @Test(arguments: ["../launcher.exe", "launcher.dll", "bin/launcher.exe", "a\"b.exe"])
    func rejectsUnsafeProgramNamesInGraphicsOverrides(program: String) {
        expectInvalid(
            [program: "wined3d"], at: ["graphics", "programOverrides"], field: "graphics.programOverrides.\(program)")
    }

    @Test func acceptsArgumentsForNamedPrograms() throws {
        let programs = ["PlayGame.exe": ["-windowed", "--width=1280"]]
        let profile = ProfileSamples.setting(programs, at: ["launch", "programArguments"])
        #expect(try ProfileSamples.validate(profile).document.launch?.programArguments == programs)
    }

    @Test(arguments: ["windowed", "-a b", "-a\nother.exe=-b", "-a\"", "-path=C:\\file", "-", ""])
    func rejectsUnsafeArgumentsForNamedPrograms(argument: String) {
        expectInvalid(
            ["PlayGame.exe": [argument]], at: ["launch", "programArguments"],
            field: "launch.programArguments.PlayGame.exe")
    }

    @Test(arguments: ["../game.exe", "game=.exe", "game.dll", "a\nb.exe"])
    func rejectsUnsafeProgramNamesForArguments(program: String) {
        expectInvalid(
            [program: ["-windowed"]], at: ["launch", "programArguments"], field: "launch.programArguments.\(program)")
    }

    @Test func rejectsArgumentsForTooManyPrograms() {
        let programs = Dictionary(uniqueKeysWithValues: (0..<17).map { ("program\($0).exe", ["-windowed"]) })
        expectInvalid(programs, at: ["launch", "programArguments"])
    }

    @Test func rejectsTooManyGraphicsOverrides() {
        let overrides = Dictionary(uniqueKeysWithValues: (0..<17).map { ("program\($0).exe", "wined3d") })
        expectInvalid(overrides, at: ["graphics", "programOverrides"])
    }
}
