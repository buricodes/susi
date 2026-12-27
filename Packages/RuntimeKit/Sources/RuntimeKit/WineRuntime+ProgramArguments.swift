extension WineRuntime {
    static let desktopOpener = ["start", "/wait", "/unix"]
    static let programArgumentRules = "WINE_PROGRAM_ARGUMENTS"

    static func programArgumentsEnvironment(_ programs: [String: [String]]) -> [String: String] {
        let rules = programs.keys.sorted().flatMap { program in
            (programs[program] ?? []).map { "\(program)=\($0)" }
        }
        return rules.isEmpty ? [:] : [programArgumentRules: rules.joined(separator: "\n")]
    }
}
