import Foundation

public enum WindowsArchitecture: String, Sendable, Equatable {
    case x86
    case x64
}

public struct WindowsExecutableInfo: Sendable, Equatable {
    public let architecture: WindowsArchitecture?
    public let isInstalledGame: Bool
}

public enum WindowsExecutableInspector {
    static let headerBytes = 4096
    static let peOffsetLocation = 0x3C
    static let machines: [UInt16: WindowsArchitecture] = [0x014C: .x86, 0x8664: .x64]
    static let engineFiles = ["UnityPlayer.dll"]
    static let engineFolders = ["Engine"]

    public static func inspect(_ executable: URL) -> WindowsExecutableInfo {
        WindowsExecutableInfo(architecture: architecture(of: executable), isInstalledGame: isInstalledGame(executable))
    }

    static func architecture(inHeader bytes: [UInt8]) -> WindowsArchitecture? {
        guard bytes.count > peOffsetLocation + 4, bytes[0] == 0x4D, bytes[1] == 0x5A else {
            return nil
        }
        let peOffset = Int(littleEndian(bytes, at: peOffsetLocation, count: 4))
        guard peOffset + 6 <= bytes.count, Array(bytes[peOffset..<peOffset + 4]) == [0x50, 0x45, 0, 0] else {
            return nil
        }
        return machines[UInt16(littleEndian(bytes, at: peOffset + 4, count: 2))]
    }

    static func isInstalledGame(_ executable: URL) -> Bool {
        let folder = executable.deletingLastPathComponent()
        let name = executable.deletingPathExtension().lastPathComponent
        let siblings = Set((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [])
        let markers = ["\(name)_Data", "\(name).pck"] + engineFiles + engineFolders
        return markers.contains { siblings.contains($0) }
    }

    private static func architecture(of executable: URL) -> WindowsArchitecture? {
        guard let handle = try? FileHandle(forReadingFrom: executable) else {
            return nil
        }
        defer { try? handle.close() }
        return architecture(inHeader: [UInt8]((try? handle.read(upToCount: headerBytes)) ?? Data()))
    }

    private static func littleEndian(_ bytes: [UInt8], at offset: Int, count: Int) -> UInt32 {
        bytes[offset..<offset + count].reversed().reduce(0) { $0 << 8 | UInt32($1) }
    }
}
