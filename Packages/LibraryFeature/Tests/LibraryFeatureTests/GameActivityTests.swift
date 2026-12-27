import LaunchKit
import Testing

@testable import LibraryFeature

struct GameActivityTests {
    static let all: [GameActivity] = [
        .idle, .preparing, .startingInSteam, .settingUpEnvironment, .updatingEnvironment,
        .installingComponent(.vcrun2022), .running,
        .stopping, .backingUp, .restoring,
        .finished(.exited(code: 0)), .finished(.exited(code: 3)),
        .finished(.crashed(signal: 11)), .finished(.programCrashed), .finished(.stoppedByUser), .closed,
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

    @Test func busyKindsAreTheActiveStatesThatAreNotRunning() {
        #expect(Self.all.filter { $0.kind == .busy } == Self.all.filter { $0.isActive && $0 != .running })
    }

    @Test func endingsSplitIntoNormalAndBad() {
        #expect(
            Self.all.filter { $0.kind == .ended } == [
                .finished(.exited(code: 0)), .finished(.stoppedByUser), .closed,
            ])
        #expect(
            Self.all.filter { $0.kind == .bad } == [
                .finished(.exited(code: 3)), .finished(.crashed(signal: 11)), .finished(.programCrashed),
                .failed(message: "x", suggestions: []),
            ])
        #expect(GameActivity.idle.kind == .ready)
    }

    @Test func onlyBusyStatesAreActive() {
        #expect(
            Self.all.filter(\.isActive) == [
                .preparing, .startingInSteam, .settingUpEnvironment, .updatingEnvironment,
                .installingComponent(.vcrun2022), .running, .stopping, .backingUp, .restoring,
            ])
    }
}
