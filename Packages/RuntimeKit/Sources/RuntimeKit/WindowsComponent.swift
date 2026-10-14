import CoreModels
import Foundation

public struct WindowsComponent: Sendable, Equatable {
    public struct Installer: Sendable, Equatable {
        public let address: String
        public let sha256: String
        public let arguments: [String]
        public let successExitCodes: Set<Int32>
    }

    public let id: WindowsComponentID
    public let installers: [Installer]
    public let nativeLibraries: [String]

    public static func named(_ id: WindowsComponentID) -> WindowsComponent {
        switch id {
        case .vcrun2022: visualCPlusPlus2022
        }
    }

    static let allowedHost = "download.visualstudio.microsoft.com"
    private static let microsoftDownloads = "https://\(allowedHost)/download/pr/"
    private static let quietInstall = ["/install", "/quiet", "/norestart"]
    private static let installerSuccessCodes: Set<Int32> = [0, 1638, 3010]

    private static let visualCPlusPlus2022 = WindowsComponent(
        id: .vcrun2022,
        installers: [
            microsoftInstaller(
                path: "990c720a-46ce-4dc7-87b9-c2eb615d34b9/"
                    + "CC0FF0EB1DC3F5188AE6300FAEF32BF5BEEBA4BDD6E8E445A9184072096B713B/VC_redist.x64.exe",
                sha256: "cc0ff0eb1dc3f5188ae6300faef32bf5beeba4bdd6e8e445a9184072096b713b"),
            microsoftInstaller(
                path: "990c720a-46ce-4dc7-87b9-c2eb615d34b9/"
                    + "0C09F2611660441084CE0DF425C51C11E147E6447963C3690F97E0B25C55ED64/VC_redist.x86.exe",
                sha256: "0c09f2611660441084ce0df425c51c11e147e6447963c3690f97e0b25c55ed64"),
        ],
        nativeLibraries: [
            "concrt140", "msvcp140", "msvcp140_1", "msvcp140_2", "msvcp140_atomic_wait", "msvcp140_codecvt_ids",
            "vcamp140", "vccorlib140", "vcomp140", "vcruntime140", "vcruntime140_1",
        ])

    private static func microsoftInstaller(path: String, sha256: String) -> Installer {
        Installer(
            address: microsoftDownloads + path, sha256: sha256, arguments: quietInstall,
            successExitCodes: installerSuccessCodes)
    }
}
