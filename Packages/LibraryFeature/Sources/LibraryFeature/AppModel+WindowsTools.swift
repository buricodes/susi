import CoreModels
import LaunchKit
import PrefixKit
import RuntimeKit

extension AppModel {
    func open(_ tool: WindowsTool, for game: GameID) async {
        do {
            let runtime = try await healthyRuntime(for: game)
            guard let prefix = try await prefixes.prefix(for: game), prefix.record.runtimeID == runtime.id,
                !runtime.prefixNeedsUpdate(prefix.wineprefix)
            else {
                throw WindowsToolError.environmentNotReady
            }
            try await tool.open(with: runtime, wineprefix: prefix.wineprefix)
        } catch {
            report(error)
        }
    }
}
