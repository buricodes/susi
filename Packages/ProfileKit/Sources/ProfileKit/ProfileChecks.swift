import CoreModels

struct ProfileChecks {
    let document: ProfileDocument
    let supportedRuntimes: Set<RuntimeID>
    let testRecords: TestRecordLoader?

    func run() throws {
        try checkIdentity()
        try checkIdentifiers()
        try checkInstallation()
        try checkRuntime()
        try checkGraphics()
        try checkDependencies()
        try checkLaunch()
        try checkCompatibility()
    }

    private func checkIdentity() throws {
        let profileID = document.profileId
        try require(
            ProfileRules.profileIDLength.contains(profileID.count) && profileID.wholeMatch(of: #/[a-z0-9-]+/#) != nil,
            "profileId", "must be 3 to 64 lowercase letters, digits or hyphens")
        try require(document.profileVersion >= 1, "profileVersion", "must be at least 1")
        try requireText(document.displayName, "displayName", maximum: ProfileRules.displayNameMaximum)
    }

    private func checkIdentifiers() throws {
        if let steamAppID = document.identifiers?.steamAppId {
            try require(steamAppID > 0, "identifiers.steamAppId", "must be positive")
        }
        for (index, hash) in (document.identifiers?.executableSHA256 ?? []).enumerated() {
            try require(
                hash.wholeMatch(of: #/[0-9a-fA-F]{64}/#) != nil,
                "identifiers.executableSHA256[\(index)]", "must be 64 hexadecimal characters")
        }
    }

    private func checkInstallation() throws {
        let executable = document.installation.executableRelativePath
        try requireRelativePath(executable, "installation.executableRelativePath")
        try require(
            executable.lowercased().hasSuffix(".exe"), "installation.executableRelativePath", "must end in .exe")
        if let workingDirectory = document.installation.workingDirectoryRelativePath {
            try requireRelativePath(workingDirectory, "installation.workingDirectoryRelativePath")
        }
    }

    private func checkRuntime() throws {
        try require(
            supportedRuntimes.contains(RuntimeID(document.runtime.runtimeId)), "runtime.runtimeId",
            "is not a runtime this app supports")
        let versions = [document.runtime.minimumVersion].compactMap { $0 } + (document.runtime.testedVersions ?? [])
        for version in versions {
            try requireVersion(version, "runtime")
        }
    }

    private func checkGraphics() throws {
        let overrides = document.graphics.programOverrides ?? [:]
        try require(
            overrides.count <= ProfileRules.programOverrideMaximum, "graphics.programOverrides", "has too many entries")
        for program in overrides.keys {
            try requireProgramName(program, "graphics.programOverrides.\(program)")
        }
    }

    private func checkDependencies() throws {
        for dependency in document.dependencies ?? [] {
            try require(
                ProfileRules.dependencyAllowlist.contains(dependency), "dependencies",
                "contains \(dependency), which is not allowed")
        }
    }

    private func checkLaunch() throws {
        let arguments = document.launch?.arguments ?? []
        try require(arguments.count <= ProfileRules.argumentCountMaximum, "launch.arguments", "has too many entries")
        for (index, argument) in arguments.enumerated() {
            try require(
                argument.count <= ProfileRules.argumentLengthMaximum && !argument.contains("\0"),
                "launch.arguments[\(index)]", "is too long or contains a NUL character")
        }
        for (name, value) in document.launch?.environment ?? [:] {
            try require(
                ProfileRules.environmentAllowlist.contains(name), "launch.environment.\(name)", "is not allowed")
            try require(
                value.count <= ProfileRules.environmentValueMaximum && !value.contains("\0"),
                "launch.environment.\(name)", "is too long or contains a NUL character")
        }
        for name in (document.launch?.dllOverrides ?? [:]).keys {
            try require(ProfileRules.dllAllowlist.contains(name), "launch.dllOverrides.\(name)", "is not allowed")
        }
        try checkProgramArguments()
    }

    private func checkProgramArguments() throws {
        let programs = document.launch?.programArguments ?? [:]
        try require(
            programs.count <= ProfileRules.programArgumentsMaximum, "launch.programArguments", "has too many entries")
        for (program, arguments) in programs {
            let field = "launch.programArguments.\(program)"
            try requireProgramName(program, field)
            try require(arguments.count <= ProfileRules.argumentCountMaximum, field, "has too many arguments")
            for argument in arguments {
                try require(
                    argument.count <= ProfileRules.argumentLengthMaximum
                        && argument.wholeMatch(of: #/-[A-Za-z0-9_.,:=+\-]+/#) != nil,
                    field, "must hold options such as -windowed, without spaces, quotes or paths")
            }
        }
    }

    private func checkCompatibility() throws {
        let compatibility = document.compatibility
        try require(
            compatibility.status != .verified || testRecords != nil, "compatibility.status",
            "cannot be verified without checking its test records")
        let configurations = compatibility.testedConfigurations ?? []
        try require(
            compatibility.status == .untested || !configurations.isEmpty, "compatibility.testedConfigurations",
            "needs at least one entry unless the status is untested")
        for (index, configuration) in configurations.enumerated() {
            let field = "compatibility.testedConfigurations[\(index)]"
            try checkTestedConfiguration(configuration, field)
            if let testRecords {
                try checkTestRecord(
                    testRecords.load(configuration.testRecord), for: configuration, "\(field).testRecord")
            }
        }
        for (index, issue) in (compatibility.knownIssues ?? []).enumerated() {
            try requireText(
                issue.summary, "compatibility.knownIssues[\(index)].summary", maximum: ProfileRules.issueSummaryMaximum)
        }
        for workaround in compatibility.workarounds ?? [] {
            try require(
                ProfileRules.workaroundAllowlist.contains(workaround), "compatibility.workarounds",
                "contains \(workaround), which is not allowed")
        }
    }

    private func checkTestedConfiguration(_ configuration: ProfileDocument.TestedConfiguration, _ field: String) throws
    {
        for (name, value) in [("macModel", configuration.macModel), ("chip", configuration.chip)] {
            try requireText(value, "\(field).\(name)", maximum: ProfileRules.shortTextMaximum)
        }
        try requireVersion(configuration.macOSVersion, "\(field).macOSVersion")
        try requireVersion(configuration.runtimeVersion, "\(field).runtimeVersion")
        try require(
            configuration.testedOn.wholeMatch(of: #/\d{4}-\d{2}-\d{2}/#) != nil, "\(field).testedOn",
            "must be YYYY-MM-DD")
        let recordFolder = "\(ProfileRules.testRecordFolder)\(document.profileId)/"
        try requireRelativePath(configuration.testRecord, "\(field).testRecord")
        try require(
            configuration.testRecord.hasPrefix(recordFolder), "\(field).testRecord", "must be inside \(recordFolder)")
    }

    private func checkTestRecord(
        _ record: TestRecord, for configuration: ProfileDocument.TestedConfiguration, _ field: String
    ) throws {
        let tested = record.configuration
        try require(
            record.profileId == document.profileId && record.profileVersion == document.profileVersion, field,
            "is for a different profile or profile version")
        try require(
            [tested.macModel, tested.chip, tested.macOSVersion, tested.runtimeVersion, record.testedOn]
                == [
                    configuration.macModel, configuration.chip, configuration.macOSVersion,
                    configuration.runtimeVersion, configuration.testedOn,
                ]
                && tested.runtimeId == document.runtime.runtimeId
                && tested.graphicsBackend == document.graphics.backend
                && (tested.programOverrides ?? [:]) == (document.graphics.programOverrides ?? [:]),
            field, "does not match the tested configuration")
        try require(
            (document.identifiers?.executableSHA256 ?? []).contains { $0.lowercased() == tested.executableSHA256 },
            field, "tested a program this profile does not identify")
        try require(
            record.supports(document.compatibility.status), field,
            "does not support the status \(document.compatibility.status.rawValue)")
    }

    private func require(_ condition: Bool, _ field: String, _ reason: String) throws {
        guard condition else {
            throw ProfileValidationError.invalidValue(field: field, reason: reason)
        }
    }

    private func requireText(_ text: String, _ field: String, maximum: Int) throws {
        try require(!text.isEmpty && text.count <= maximum, field, "must be 1 to \(maximum) characters")
        try require(
            text.unicodeScalars.allSatisfy { $0.properties.generalCategory != .control }, field,
            "contains control characters")
    }

    private func requireVersion(_ version: String, _ field: String) throws {
        try require(version.wholeMatch(of: #/\d+(\.\d+){0,3}/#) != nil, field, "must be a version such as 11.0")
    }

    private func requireProgramName(_ program: String, _ field: String) throws {
        try require(
            program.wholeMatch(of: #/[A-Za-z0-9 ._()\-]+\.(exe|EXE|Exe)/#) != nil, field,
            "must be a program file name such as launcher.exe")
    }

    private func requireRelativePath(_ path: String, _ field: String) throws {
        let segments = path.split(separator: "/", omittingEmptySubsequences: false)
        try require(
            path.count <= ProfileRules.pathMaximum && segments.allSatisfy { SafePathComponent(String($0)) != nil },
            field, "must be a relative path with forward slashes and no empty, . or .. parts")
    }
}
