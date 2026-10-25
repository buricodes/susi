import CoreModels
import Foundation
import Testing

@testable import PrefixKit

struct GameSettingWorkaroundsTests {
    private let root: URL
    private let wineprefix: URL
    private let documents: URL
    private let settings: URL

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(
            path: "GameSettingWorkaroundsTests-\(UUID().uuidString)")
        wineprefix = root.appending(path: "wine")
        documents = wineprefix.appending(path: "drive_c/users/someone/Documents")
        try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
        try Data().write(to: documents.appending(path: PrivateUserFolders.marker))
        settings = documents.appending(
            path: GameSettingWorkarounds.setting(for: .rdr2Direct3D12).documentsPath)
    }

    @Test func changesOnlyTheNamedValueInAnExistingSettingsFile() throws {
        try FileManager.default.createDirectory(
            at: settings.deletingLastPathComponent(), withIntermediateDirectories: true)
        let original = """
            <rage__fwuiSystemSettingsCollection>
              <advancedGraphics>
                <API>kSettingAPI_Vulkan</API>
                <locked value="false" />
              </advancedGraphics>
            </rage__fwuiSystemSettingsCollection>
            """
        try Data(original.utf8).write(to: settings)
        try GameSettingWorkarounds.apply([.rdr2Direct3D12], in: wineprefix)
        let expected = original.replacingOccurrences(of: "kSettingAPI_Vulkan", with: "kSettingAPI_DX12")
        #expect(try String(contentsOf: settings, encoding: .utf8) == expected)
    }

    @Test func writesAMinimalSettingsFileWhenTheGameHasNoneYet() throws {
        try GameSettingWorkarounds.apply([.rdr2Direct3D12], in: wineprefix)
        let text = try String(contentsOf: settings, encoding: .utf8)
        #expect(
            text.contains(
                "<rage__fwuiSystemSettingsCollection><advancedGraphics><API>kSettingAPI_DX12</API>"
                    + "</advancedGraphics></rage__fwuiSystemSettingsCollection>"))
    }

    @Test func neverWritesThroughALinkToTheMacsDocuments() throws {
        let macDocuments = root.appending(path: "MacDocuments")
        try FileManager.default.createDirectory(at: macDocuments, withIntermediateDirectories: true)
        try FileManager.default.removeItem(at: documents)
        try FileManager.default.createSymbolicLink(at: documents, withDestinationURL: macDocuments)
        try GameSettingWorkarounds.apply([.rdr2Direct3D12], in: wineprefix)
        #expect(try FileManager.default.contentsOfDirectory(atPath: macDocuments.path).isEmpty)
    }

    @Test func leavesAFolderWithoutSusisMarkerAlone() throws {
        try FileManager.default.removeItem(at: documents.appending(path: PrivateUserFolders.marker))
        try GameSettingWorkarounds.apply([.rdr2Direct3D12], in: wineprefix)
        #expect(!FileManager.default.fileExists(atPath: settings.path))
    }
}
