import CoreModels
import Foundation

public struct GraphicsConfiguration: Sendable, Equatable {
    public let defaultBackend: GraphicsBackend
    public let programOverrides: [String: GraphicsBackend]

    public init(defaultBackend: GraphicsBackend, programOverrides: [String: GraphicsBackend] = [:]) {
        self.defaultBackend = defaultBackend
        self.programOverrides = programOverrides
    }

    public var backends: Set<GraphicsBackend> {
        Set([defaultBackend] + programOverrides.values)
    }

    func replacing(_ old: GraphicsBackend, with new: GraphicsBackend) -> GraphicsConfiguration {
        let swap = { (backend: GraphicsBackend) in backend == old ? new : backend }
        return GraphicsConfiguration(
            defaultBackend: swap(defaultBackend), programOverrides: programOverrides.mapValues(swap))
    }

    static func isSafeProgramName(_ name: String) -> Bool {
        name.wholeMatch(of: #/[A-Za-z0-9 ._()\-]+\.(exe|EXE|Exe)/#) != nil
    }
}
