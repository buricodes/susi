import DiagnosticsKit
import Foundation
import LaunchKit
import RuntimeKit

struct DiagnosticsReport: Encodable, Sendable {
    struct Runtime: Encodable, Sendable {
        let name: String
        let isPreferred: Bool
        let version: String?
        let problem: String?
    }

    let createdAt: Date
    let appVersion: String
    let host: HostInfo
    let game: LibraryEntry
    let runtimes: [Runtime]
    let lastOutcome: LaunchOutcome?
    let findings: [LogFinding]
}

extension DiagnosticsReport.Runtime {
    init(_ status: RuntimeManager.Status, preferred: URL?) {
        name = RuntimeNaming.displayName(for: status.installation)
        isPreferred = status.installation == preferred
        switch status.health {
        case .healthy(let info):
            version = info.version
            problem = nil
        case .unhealthy(let error):
            version = nil
            problem = error.technicalDetail
        }
    }
}
