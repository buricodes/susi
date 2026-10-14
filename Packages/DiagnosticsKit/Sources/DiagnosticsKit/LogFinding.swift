import CoreModels

public struct LogFinding: Sendable, Hashable, Encodable {
    public let category: FailureCategory
    public let summary: String
    public let suggestion: String?

    static let programCrash = LogFinding(
        category: .crash, summary: "A Windows program crashed. Wine wrote the details to the error log.",
        suggestion: "If a launcher or other helper program crashed, try the other graphics option for it.")

    static let crossProcessDrawing = LogFinding(
        category: .configurationError,
        summary: "The game draws its picture in a separate program, which the graphics translation cannot show "
            + "yet, so its window may stay empty.",
        suggestion: "If the game is built on Chromium (NW.js, Electron or CEF), add --in-process-gpu to its "
            + "launch options.")

    static let exceptionStackFailure = LogFinding(
        category: .knownIncompatibility,
        summary: "Wine ran out of stack space while handling an error. This often happens with 32 bit Windows "
            + "programs on macOS.",
        suggestion: "Use the 64 bit version of the game if there is one.")

    static let unsupportedSharedTexture = LogFinding(
        category: .configurationError,
        summary: "A program asked DXMT for shared textures (IDXGIKeyedMutex), which DXMT does not support.",
        suggestion: "Set that program, often a launcher, to Wine's own graphics in Graphics settings.")

    static func missingLibrary(_ name: String) -> LogFinding {
        LogFinding(
            category: .missingDependency, summary: "The game needs \(name), which is not installed.",
            suggestion: "Check that the game's folder is complete. If the file is part of Microsoft's Visual C++ "
                + "runtime (names starting msvcp, vcruntime or concrt), turn it on under Windows Components.")
    }
}
