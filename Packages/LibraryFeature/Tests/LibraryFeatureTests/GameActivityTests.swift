import LaunchKit
import Testing

@testable import LibraryFeature

struct GameActivityTests {
    static let all: [GameActivity] = [
        .idle, .preparing, .settingUpEnvironment, .updatingEnvironment, .installingComponent(.vcrun2022), .running,
        .stopping, .backingUp, .restoring,
        .finished(.exited(code: 0)), .finished(.exited(code: 3)),
        .finished(.crashed(signal: 11)), .finished(.programCrashed), .finished(.stoppedByUser),
        .failed(message: "x", suggestions: []),
    ]

    @Test(arguments: all)
    func everyStateHasTextAndAnIcon(activity: GameActivity) {
        #expect(!activity.title.isEmpty)
        #expect(!activity.symbolName.isEmpty)
    }

    @Test func everyStateHasDistinctText() {
        #expect(Set(Self.all.map(\.title)).count == Self.all.count)
    }

    @Test func onlyBusyStatesAreActive() {
        #expect(
            Self.all.filter(\.isActive) == [
                .preparing, .settingUpEnvironment, .updatingEnvironment, .installingComponent(.vcrun2022), .running,
                .stopping, .backingUp, .restoring,
            ])
    }
}
