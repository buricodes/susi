import Foundation

extension WineRuntime {
    static let videoPluginsFolder = "lib/gstreamer-1.0"
    static let videoRegistryFile = "gstreamer-registry.bin"

    var playsVideo: Bool {
        FileManager.default.fileExists(atPath: videoPlugins.path)
    }

    var videoPlugins: URL {
        installation.appending(path: Self.videoPluginsFolder, directoryHint: .isDirectory)
    }

    func videoEnvironment(in prefix: URL) -> [String: String] {
        guard playsVideo else {
            return [:]
        }
        return [
            "GST_PLUGIN_SYSTEM_PATH": videoPlugins.path,
            "GST_REGISTRY": prefix.appending(path: Self.videoRegistryFile).path,
            "GST_REGISTRY_FORK": "no",
        ]
    }
}
