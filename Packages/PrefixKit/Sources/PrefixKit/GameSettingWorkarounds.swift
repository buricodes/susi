import CoreModels
import Foundation

public enum GameSettingWorkarounds {
    struct Setting: Equatable {
        let documentsPath: String
        let elementPath: [String]
        let value: String
    }

    static let documentsFolder = "Documents"

    static func setting(for workaround: WorkaroundID) -> Setting {
        switch workaround {
        case .rdr2Direct3D12:
            Setting(
                documentsPath: "Rockstar Games/Red Dead Redemption 2/Settings/system.xml",
                elementPath: ["rage__fwuiSystemSettingsCollection", "advancedGraphics", "API"],
                value: "kSettingAPI_DX12")
        }
    }

    public static func apply(_ workarounds: [WorkaroundID], in wineprefix: URL) throws {
        for account in PrivateUserFolders.accounts(in: wineprefix) {
            let documents = account.appending(path: documentsFolder, directoryHint: .isDirectory)
            guard PrivateUserFolders.isPrivate(documents) else {
                continue
            }
            for workaround in workarounds {
                try apply(setting(for: workaround), inDocuments: documents)
            }
        }
    }

    static func apply(_ setting: Setting, inDocuments documents: URL) throws {
        let file = documents.appending(path: setting.documentsPath)
        do {
            guard FileManager.default.fileExists(atPath: file.path) else {
                try FileManager.default.createDirectory(
                    at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
                try Data(minimalDocument(for: setting).utf8).write(to: file)
                return
            }
            let text = try String(contentsOf: file, encoding: .utf8)
            if let updated = replacingValue(of: setting, in: text), updated != text {
                try Data(updated.utf8).write(to: file, options: .atomic)
            }
        } catch {
            throw PrefixError.cannotCreate(path: file.path, reason: "\(error)")
        }
    }

    static func replacingValue(of setting: Setting, in text: String) -> String? {
        guard let element = setting.elementPath.last, let opening = text.range(of: "<\(element)>"),
            let closing = text.range(of: "</\(element)>", range: opening.upperBound..<text.endIndex)
        else {
            return nil
        }
        return text.replacingCharacters(in: opening.upperBound..<closing.lowerBound, with: setting.value)
    }

    static func minimalDocument(for setting: Setting) -> String {
        let opening = setting.elementPath.map { "<\($0)>" }.joined()
        let closing = setting.elementPath.reversed().map { "</\($0)>" }.joined()
        return "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n\(opening)\(setting.value)\(closing)\n"
    }
}
