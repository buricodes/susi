import CoreModels

public enum RuntimeError: UserFacingError, Equatable {
    case missingFiles(path: String)
    case rosettaMissing
    case blockedByMacOS(path: String)
    case cannotStart(path: String, reason: String)
    case timedOut(path: String, timeout: Duration)
    case failed(path: String, exitCode: Int32, standardError: String)
    case unexpectedOutput(path: String, output: String)
    case unreadableExecutable(path: String, reason: String)
    case unsupportedGraphicsBackend(GraphicsBackend)
    case unsafeProgramName(String)
    case graphicsSetupFailed(reason: String)
    case downloadFailed(address: String, reason: String)
    case checksumMismatch(address: String, expected: String, actual: String)
    case componentInstallFailed(component: WindowsComponentID, reason: String)
    case d3dmetalImportFailed(reason: String)
    case runtimeInstallFailed(reason: String)

    public var category: FailureCategory {
        switch self {
        case .missingFiles, .rosettaMissing, .cannotStart:
            .runtimeMissing
        case .blockedByMacOS:
            .configurationError
        case .failed:
            .crash
        case .timedOut, .unexpectedOutput, .unreadableExecutable, .graphicsSetupFailed, .downloadFailed:
            .unknown
        case .checksumMismatch, .componentInstallFailed:
            .missingDependency
        case .unsupportedGraphicsBackend, .unsafeProgramName, .d3dmetalImportFailed:
            .configurationError
        case .runtimeInstallFailed:
            .runtimeMissing
        }
    }

    public var userMessage: String {
        switch self {
        case .missingFiles, .cannotStart, .unreadableExecutable:
            "Wine could not be found or is incomplete."
        case .rosettaMissing:
            "Rosetta 2 is not installed. Wine needs it to run on Apple Silicon."
        case .blockedByMacOS:
            "macOS stopped Wine from running because it has not been approved yet."
        case .timedOut:
            "Wine did not respond in time."
        case .failed, .unexpectedOutput:
            "Wine started but did not work as expected."
        case .unsupportedGraphicsBackend(let backend):
            "This Wine cannot provide the \(backend.rawValue) graphics backend this game is set to use."
        case .unsafeProgramName:
            "A per program graphics setting names a program that is not allowed."
        case .graphicsSetupFailed:
            "The game's graphics could not be set up."
        case .downloadFailed:
            "A Windows component could not be downloaded. Check your internet connection."
        case .checksumMismatch:
            "A downloaded Windows component was not the expected file, so it was deleted and not installed."
        case .componentInstallFailed(let component, _):
            "\(component.displayName) could not be installed."
        case .d3dmetalImportFailed:
            "D3DMetal could not be taken from that file."
        case .runtimeInstallFailed:
            "The Wine runtime could not be installed, so nothing was changed."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .missingFiles(let path):
            "Missing or not executable: \(path)"
        case .rosettaMissing:
            "arch -x86_64 /usr/bin/true failed"
        case .blockedByMacOS(let path):
            "\(path) was killed by a signal before producing output, as Gatekeeper does"
        case .cannotStart(let path, let reason):
            "Cannot start \(path): \(reason)"
        case .timedOut(let path, let timeout):
            "\(path) did not finish within \(timeout)"
        case .failed(let path, let exitCode, let standardError):
            "\(path) exited with \(exitCode): \(standardError)"
        case .unexpectedOutput(let path, let output):
            "Unexpected output from \(path): \(output)"
        case .unreadableExecutable(let path, let reason):
            "Cannot read \(path): \(reason)"
        case .unsupportedGraphicsBackend(let backend):
            "Graphics backend \(backend.rawValue) is not available in this runtime"
        case .unsafeProgramName(let name):
            "Unsafe program name in graphics overrides: \(name)"
        case .graphicsSetupFailed(let reason):
            "Graphics setup failed: \(reason)"
        case .downloadFailed(let address, let reason):
            "Download of \(address) failed: \(reason)"
        case .checksumMismatch(let address, let expected, let actual):
            "\(address) has SHA 256 \(actual), expected \(expected)"
        case .componentInstallFailed(let component, let reason):
            "Installing \(component.rawValue) failed: \(reason)"
        case .d3dmetalImportFailed(let reason):
            "D3DMetal import failed: \(reason)"
        case .runtimeInstallFailed(let reason):
            "Runtime install failed: \(reason)"
        }
    }

    public var suggestedActions: [SuggestedAction] {
        switch self {
        case .rosettaMissing:
            [SuggestedAction(title: "Install Rosetta 2 by running: softwareupdate --install-rosetta")]
        case .blockedByMacOS:
            [SuggestedAction(title: "Open System Settings, Privacy & Security, and choose Open Anyway for Wine")]
        case .checksumMismatch:
            [SuggestedAction(title: "Microsoft may have replaced the file. Update Susi, which pins the expected file")]
        case .d3dmetalImportFailed:
            [
                SuggestedAction(
                    title: "Choose the Game Porting Toolkit disk image you downloaded from developer.apple.com")
            ]
        case .runtimeInstallFailed:
            [
                SuggestedAction(
                    title: "Check your internet connection and try again, or choose the runtime file Susi offers")
            ]
        default:
            []
        }
    }
}
