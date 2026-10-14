import Darwin
import Foundation

public struct HostInfo: Sendable, Equatable, Encodable {
    public let macModel: String
    public let chip: String
    public let macOSVersion: String
    public let architecture: RuntimeArchitecture

    public static func current() -> HostInfo {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return HostInfo(
            macModel: systemValue("hw.model") ?? "unknown",
            chip: systemValue("machdep.cpu.brand_string") ?? "unknown",
            macOSVersion: "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)",
            architecture: hostArchitecture)
    }

    private static var hostArchitecture: RuntimeArchitecture {
        #if arch(arm64)
            .appleSilicon
        #else
            .intel
        #endif
    }

    private static func systemValue(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else {
            return nil
        }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else {
            return nil
        }
        return String(bytes: buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, encoding: .utf8)
    }
}
