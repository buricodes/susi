import Testing

@testable import LaunchKit

struct EpicTextTests {
    @Test(arguments: [
        ("theHunter: Call of the Wild?", "theHunter: Call of the Wild"),
        ("Fallout New Vegas?: Gun Runners? Arsenal?", "Fallout New Vegas: Gun Runners Arsenal"),
        ("Shadowrun: Dragonfall - Director?s Cut", "Shadowrun: Dragonfall - Director’s Cut"),
        ("Dragon Age: Inquisition ? Game of the Year Edition", "Dragon Age: Inquisition - Game of the Year Edition"),
        ("PAYDAY 2", "PAYDAY 2"),
    ])
    func repairsTitlesWhoseSignsEpicReplaced(written: String, expected: String) {
        #expect(EpicText.title(written) == expected)
    }

    @Test func keepsRealQuestionsInSummaries() {
        #expect(EpicText.summary("the Hot Wheels? universe. It?s big.") == "the Hot Wheels universe. It’s big.")
        #expect(EpicText.summary("Can you survive? Find out. Ready?") == "Can you survive? Find out. Ready?")
    }
}
