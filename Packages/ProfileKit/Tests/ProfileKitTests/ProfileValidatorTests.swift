import CoreModels
import Foundation
import ProfileKit
import Testing

struct ProfileValidatorTests {
    @Test func acceptsAValidProfile() throws {
        let profile = try ProfileSamples.validate(ProfileSamples.valid())
        #expect(profile.profileID == ProfileID("example-game"))
        #expect(profile.runtimeID == RuntimeID("wine"))
        #expect(profile.document.graphics.backend == .dxmt)
    }

    @Test func rejectsFilesOverTheSizeLimit() throws {
        var data = try JSONSerialization.data(withJSONObject: ProfileSamples.valid())
        data.append(Data(repeating: 0x20, count: ProfileRules.maximumFileBytes))
        #expect(throws: ProfileValidationError.tooLarge(bytes: data.count)) {
            try ProfileSamples.validator.validate(data)
        }
    }

    @Test(arguments: ["{ not json", "[1, 2]", "\"text\""])
    func rejectsContentThatIsNotAJSONObject(text: String) {
        #expect(throws: ProfileValidationError.self) {
            try ProfileSamples.validator.validate(Data(text.utf8))
        }
    }

    @Test func rejectsOtherSchemaVersions() {
        #expect(throws: ProfileValidationError.unsupportedSchemaVersion(2)) {
            try ProfileSamples.validate(ProfileSamples.setting(2, at: ["schemaVersion"]))
        }
    }

    @Test(arguments: [["script"], ["launch", "command"], ["installation", "postInstallHook"], ["graphics", "url"]])
    func rejectsUnknownFieldsAnywhere(path: [String]) {
        #expect(throws: ProfileValidationError.unknownField(path.joined(separator: "."))) {
            try ProfileSamples.validate(ProfileSamples.setting("rm -rf ~", at: path))
        }
    }

    @Test func rejectsUnknownFieldsInsideArrays() {
        var configuration = ProfileSamples.valid()
        var compatibility = configuration["compatibility"] as? [String: Any] ?? [:]
        compatibility["testedConfigurations"] = [["macModel": "x", "extra": "y"]]
        configuration["compatibility"] = compatibility
        #expect(throws: ProfileValidationError.unknownField("compatibility.testedConfigurations[0].extra")) {
            try ProfileSamples.validate(configuration)
        }
    }

    @Test func rejectsMissingRequiredFields() {
        #expect(throws: ProfileValidationError.missingField("installation")) {
            try ProfileSamples.validate(ProfileSamples.setting(nil, at: ["installation"]))
        }
    }

    @Test func rejectsValuesOfTheWrongType() {
        #expect(throws: ProfileValidationError.invalidValue(field: "profileVersion", reason: "has the wrong type")) {
            try ProfileSamples.validate(ProfileSamples.setting("3", at: ["profileVersion"]))
        }
    }

    @Test(arguments: [
        (["graphics", "backend"], "opengl-hack"),
        (["launch", "dllOverrides", "d3d11"], "evil"),
        (["installation", "method"], "download"),
        (["compatibility", "status"], "works"),
    ])
    func rejectsValuesOutsideTheAllowedLists(path: [String], value: String) {
        #expect(throws: ProfileValidationError.self) {
            try ProfileSamples.validate(ProfileSamples.setting(value, at: path))
        }
    }
}
