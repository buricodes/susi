import CoreModels
import Foundation
import ProfileKit
import Testing

struct SchemaFileConsistencyTests {
    private static let schemasFolder = URL(filePath: #filePath)
        .deletingLastPathComponent().appending(path: "../../../../Schemas").standardizedFileURL

    private static func json(_ relativePath: String) throws -> Any {
        try JSONSerialization.jsonObject(with: Data(contentsOf: schemasFolder.appending(path: relativePath)))
    }

    private static func schema(_ path: String...) throws -> [String: Any] {
        var node = try json("profile.v1.schema.json") as? [String: Any] ?? [:]
        for key in path {
            node = node[key] as? [String: Any] ?? [:]
        }
        return node
    }

    private static func strings(_ value: Any?) -> Set<String> {
        Set(value as? [String] ?? [])
    }

    @Test func graphicsBackendsMatch() throws {
        let values = Self.strings(try Self.schema("properties", "graphics", "properties", "backend")["enum"])
        #expect(values == Set(GraphicsBackend.allCases.map(\.rawValue)))
    }

    @Test func installationMethodsMatch() throws {
        let values = Self.strings(try Self.schema("properties", "installation", "properties", "method")["enum"])
        #expect(values == Set(ProfileDocument.InstallationMethod.allCases.map(\.rawValue)))
    }

    @Test func compatibilityStatusesMatchApartFromVerified() throws {
        let values = Self.strings(try Self.schema("properties", "compatibility", "properties", "status")["enum"])
        #expect(values == Set(CompatibilityStatus.allCases.filter { $0 != .verified }.map(\.rawValue)))
    }

    @Test func dllOverrideValuesMatch() throws {
        let overrides = try Self.schema("properties", "launch", "properties", "dllOverrides")
        let values = Self.strings((overrides["additionalProperties"] as? [String: Any])?["enum"])
        #expect(values == Set(ProfileDocument.DLLOverride.allCases.map(\.rawValue)))
    }

    @Test func allowlistFilesMatch() throws {
        #expect(Self.strings(try Self.json("allowlists/environment.json")) == ProfileRules.environmentAllowlist)
        #expect(Self.strings(try Self.json("allowlists/dependencies.json")) == ProfileRules.dependencyAllowlist)
        #expect(Self.strings(try Self.json("allowlists/dlls.json")) == ProfileRules.dllAllowlist)
        #expect(Self.strings(try Self.json("allowlists/workarounds.json")) == ProfileRules.workaroundAllowlist)
    }

    @Test func schemaAllowlistsMatch() throws {
        let launch = try Self.schema("properties", "launch", "properties")
        let environment = (launch["environment"] as? [String: Any])?["propertyNames"] as? [String: Any]
        let dlls = (launch["dllOverrides"] as? [String: Any])?["propertyNames"] as? [String: Any]
        #expect(Self.strings(environment?["enum"]) == ProfileRules.environmentAllowlist)
        #expect(Self.strings(dlls?["enum"]) == ProfileRules.dllAllowlist)
        let workarounds = try Self.schema("properties", "compatibility", "properties", "workarounds")
        #expect(Self.strings((workarounds["items"] as? [String: Any])?["enum"]) == ProfileRules.workaroundAllowlist)
    }

    @Test func limitsMatch() throws {
        let properties = try Self.schema("properties")
        let displayName = properties["displayName"] as? [String: Any]
        let arguments = (try Self.schema("properties", "launch", "properties"))["arguments"] as? [String: Any]
        let programs = (try Self.schema("properties", "launch", "properties"))["programArguments"] as? [String: Any]
        #expect(programs?["maxProperties"] as? Int == ProfileRules.programArgumentsMaximum)
        #expect(displayName?["maxLength"] as? Int == ProfileRules.displayNameMaximum)
        #expect(arguments?["maxItems"] as? Int == ProfileRules.argumentCountMaximum)
    }
}
