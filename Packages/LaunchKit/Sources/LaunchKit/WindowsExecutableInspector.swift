import Foundation

public enum WindowsArchitecture: String, Sendable, Equatable {
    case x86
    case x64
}

public struct WindowsExecutableInfo: Sendable, Equatable {
    public let architecture: WindowsArchitecture?
    public let isInstalledGame: Bool
    public let isInstaller: Bool
    public let suggestedName: String
    public let bytes: Int?
}

public enum WindowsExecutableInspector {
    static let headerBytes = 4096
    static let peOffsetLocation = 0x3C
    static let wixBundleSection = ".wixburn"
    static let installerSections: Set<String> = [wixBundleSection, ".ndata"]
    static let wixSilentInstall = ["/quiet", "/norestart"]
    static let machines: [UInt16: WindowsArchitecture] = [0x014C: .x86, 0x8664: .x64]

    public static func inspect(_ executable: URL) -> WindowsExecutableInfo {
        let isInstalledGame = isInstalledGame(executable)
        return WindowsExecutableInfo(
            architecture: architecture(of: executable), isInstalledGame: isInstalledGame,
            isInstaller: !isInstalledGame && isInstaller(executable),
            suggestedName: WindowsProgramName.suggested(for: executable),
            bytes: try? executable.resourceValues(forKeys: [.fileSizeKey]).fileSize)
    }

    static func isInstaller(_ file: URL) -> Bool {
        WindowsInstallerPackage.isPackage(file)
            || WindowsProgramName.soundsLikeInstaller(file.deletingPathExtension().lastPathComponent)
            || !installerSections.isDisjoint(with: PEImports.sectionNames(of: file))
    }

    public static func silentInstallArguments(for installer: URL) -> [String] {
        PEImports.sectionNames(of: installer).contains(wixBundleSection) ? wixSilentInstall : []
    }

    static func architecture(inHeader bytes: [UInt8]) -> WindowsArchitecture? {
        peOffset(inHeader: bytes).flatMap { machines[UInt16(littleEndian(bytes, at: $0 + 4, count: 2))] }
    }

    static func peOffset(inHeader bytes: [UInt8]) -> Int? {
        guard bytes.count > peOffsetLocation + 4, bytes[0] == 0x4D, bytes[1] == 0x5A else {
            return nil
        }
        let peOffset = Int(littleEndian(bytes, at: peOffsetLocation, count: 4))
        guard peOffset + 6 <= bytes.count, Array(bytes[peOffset..<peOffset + 4]) == [0x50, 0x45, 0, 0] else {
            return nil
        }
        return peOffset
    }

    static func isInstalledGame(_ executable: URL) -> Bool {
        GameInspector.engine(of: executable) != nil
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
