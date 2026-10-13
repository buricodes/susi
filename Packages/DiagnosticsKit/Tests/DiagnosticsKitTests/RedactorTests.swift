import DiagnosticsKit
import Foundation
import Testing

struct RedactorTests {
    private let redactor: Redactor

    init() throws {
        redactor = try Redactor(
            homeDirectory: URL(filePath: "/Users/testuser"),
            userName: "testuser",
            environment: ["STEAM_API_KEY": "fake-key-4f9a", "PATH": "/usr/bin", "TOKEN": "abc"])
    }

    @Test func redactsAuthorizationHeaders() {
        #expect(redactor.redact("Authorization: Bearer fake.header.value") == "Authorization: [REDACTED]")
    }

    @Test func redactsQuotedJSONSecrets() {
        let line = #"{"access_token": "fake-token-value", "user": "x"}"#
        #expect(redactor.redact(line) == #"{"access_token": [REDACTED], "user": "x"}"#)
    }

    @Test func redactsSecretsInQueryStrings() {
        let line = "GET /login?password=hunter2&lang=en"
        #expect(redactor.redact(line) == "GET /login?password=[REDACTED]&lang=en")
    }

    @Test func redactsSteamLoginCookies() {
        #expect(redactor.redact("steamLoginSecure=fakecookie123; path=/") == "steamLoginSecure=[REDACTED]; path=/")
    }

    @Test func redactsTokensInTheMiddleOfALine() {
        let line = "refresh eyJhbGciOiJFZERTQSJ9.eyJzdWIiOiJmYWtlIn0.ZmFrZXNpZw then continue"
        #expect(redactor.redact(line) == "refresh [REDACTED_TOKEN] then continue")
    }

    @Test(arguments: [
        (#"x"password"=hunter2"#, #"x"password"=[REDACTED]"#), ("a.b@example.com", "[REDACTED_EMAIL]"),
        ("log: my_session-id: abc123", "log: my_session-id: [REDACTED]"),
        ("several\nlines token=abc\nend", "several\nlines token=[REDACTED]\nend"),
    ])
    func redactsSecretsWhereverTheyStart(line: String, expected: String) {
        #expect(redactor.redact(line) == expected)
    }

    @Test func redactsSteamIDs() {
        #expect(redactor.redact("logged on 76561197960287930 ok") == "logged on [REDACTED_STEAM_ID] ok")
    }

    @Test func redactsEmailAddresses() {
        #expect(redactor.redact("contact test.user+x@example.com now") == "contact [REDACTED_EMAIL] now")
    }

    @Test func replacesHomeDirectoryWithTilde() {
        #expect(redactor.redact("open /Users/testuser/Wine/log.txt") == "open ~/Wine/log.txt")
    }

    @Test func leavesSimilarHomeDirectoriesAlone() {
        #expect(redactor.redact("/Users/testuser2/file") == "/Users/testuser2/file")
    }

    @Test func redactsUserNameInWindowsPaths() {
        #expect(redactor.redact(#"C:\users\testuser\AppData"#) == #"C:\users\[USER]\AppData"#)
    }

    @Test func redactsUserNameIgnoringCase() {
        #expect(redactor.redact("Z:\\Users\\TestUser\\x") == "Z:\\Users\\[USER]\\x")
    }

    @Test func redactsValuesOfSensitiveEnvironmentVariables() {
        #expect(redactor.redact("using fake-key-4f9a for requests") == "using [REDACTED] for requests")
    }

    @Test func ignoresShortSensitiveValuesToAvoidOverRedaction() {
        #expect(redactor.redact("abc def") == "abc def")
    }

    @Test func ignoresValuesOfOrdinaryEnvironmentVariables() {
        #expect(redactor.redact("found /usr/bin/true") == "found /usr/bin/true")
    }

    @Test func leavesOrdinaryLogLinesUnchanged() {
        let line = "0114:fixme:keyboard:NtUserActivateKeyboardLayout Changing user locale is not supported"
        #expect(redactor.redact(line) == line)
    }
}
