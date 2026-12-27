import CoreModels

public enum CompatibilityMatrix {
    static let statusNames: [CompatibilityStatus: String] = [
        .verified: "Verified", .partiallyWorking: "Partially working", .knownIssues: "Known issues",
        .untested: "Untested", .incompatible: "Incompatible",
    ]
    static let backendNames: [GraphicsBackend: String] = [
        .dxmt: "DXMT", .wined3d: "Wine's own", .d3dmetal: "D3DMetal", .dxvk: "DXVK",
    ]
    static let introduction = """
        # Compatibility

        Generated from `Profiles/` and `test-records/` by `make compatibility`; do not edit by hand. \\
        A status is only as good as its test record (`docs/TESTING.md`). Nothing here is verified yet.

        | Game | Status | Graphics | Tested on | Known issues |
        |---|---|---|---|---|
        """

    public static func markdown(for profiles: [ValidatedProfile]) -> String {
        let rows = profiles.map(\.document).sorted { $0.displayName.lowercased() < $1.displayName.lowercased() }
            .map(row)
        return ([introduction] + rows).joined(separator: "\n") + "\n"
    }

    private static func row(_ document: ProfileDocument) -> String {
        let compatibility = document.compatibility
        let tested = (compatibility.testedConfigurations ?? []).map {
            "\($0.chip), macOS \($0.macOSVersion), Wine \($0.runtimeVersion), \($0.testedOn)"
        }
        let issues = (compatibility.knownIssues ?? []).map { "\($0.severity.rawValue): \($0.summary)" }
        let cells = [
            document.displayName, statusNames[compatibility.status] ?? compatibility.status.rawValue,
            backendNames[document.graphics.backend] ?? document.graphics.backend.rawValue,
            tested.isEmpty ? "Not tested" : tested.joined(separator: "<br>"),
            issues.isEmpty ? "None recorded" : issues.joined(separator: "<br>"),
        ]
        return "| " + cells.map { $0.replacingOccurrences(of: "|", with: "\\\\|") }.joined(separator: " | ") + " |"
    }
}
