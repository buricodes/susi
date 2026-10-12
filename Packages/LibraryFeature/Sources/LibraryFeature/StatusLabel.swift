import SwiftUI

struct StatusLabel: View {
    let activity: GameActivity

    var body: some View {
        Label(activity.title, systemImage: activity.symbolName)
            .accessibilityLabel("Status: \(activity.title)")
    }
}
