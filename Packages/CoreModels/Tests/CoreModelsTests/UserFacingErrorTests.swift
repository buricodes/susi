import CoreModels
import Testing

struct UserFacingErrorTests {
    private struct SampleError: UserFacingError {
        let category = FailureCategory.crash
        let userMessage = "The game closed unexpectedly."
        let technicalDetail = "exit code 3"
    }

    @Test func suggestedActionsDefaultToNone() {
        #expect(SampleError().suggestedActions.isEmpty)
    }
}
