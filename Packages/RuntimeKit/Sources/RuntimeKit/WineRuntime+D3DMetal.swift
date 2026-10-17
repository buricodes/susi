import Foundation

extension WineRuntime {
    public func usesD3DMetal(in prefix: URL) -> Bool {
        usesD3DMetal
            && FileManager.default.fileExists(atPath: prefix.appending(path: WineLaunchSettings.d3dmetalMarker).path)
    }
}
