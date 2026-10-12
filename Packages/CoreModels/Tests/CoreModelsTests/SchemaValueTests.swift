import CoreModels
import Testing

struct SchemaValueTests {
    @Test func compatibilityStatusesMatchProfileSchema() {
        let values = CompatibilityStatus.allCases.map(\.rawValue)
        #expect(values == ["verified", "partiallyWorking", "knownIssues", "untested", "incompatible"])
    }

    @Test func failureCategoriesMatchRequirementFRDIAG02() {
        let values = FailureCategory.allCases.map(\.rawValue)
        #expect(
            values == [
                "runtimeMissing", "configurationError", "missingDependency", "knownIncompatibility", "crash", "unknown",
            ]
        )
    }
}
