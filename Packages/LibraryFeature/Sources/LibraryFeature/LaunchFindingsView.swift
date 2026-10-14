import DiagnosticsKit
import SwiftUI

struct LaunchFindingsView: View {
    let findings: [LogFinding]

    var body: some View {
        ForEach(findings, id: \.self) { finding in
            VStack(alignment: .leading, spacing: 4) {
                Label(finding.summary, systemImage: "exclamationmark.triangle")
                if let suggestion = finding.suggestion {
                    Label(suggestion, systemImage: "lightbulb").foregroundStyle(.secondary)
                }
            }
        }
    }
}
