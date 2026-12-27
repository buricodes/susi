import CoreModels
import Foundation
import Testing

@testable import LaunchKit

struct GameInspectorTests {
    private static let fixtures = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../TestFixtures/WindowsPrograms/build").standardizedFileURL
    private let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "GameInspectorTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    private func fixture(_ name: String) throws -> URL {
        let url = Self.fixtures.appending(path: name)
        try #require(FileManager.default.fileExists(atPath: url.path), "Run make fixtures first")
        return url
    }

    @Test func readsTheGraphicsLibrariesARealProgramImports() throws {
        #expect(GameInspector.inspect(try fixture("d3d11-triangle.exe")).graphicsAPIs == [.direct3D11])
        #expect(GameInspector.inspect(try fixture("d3d12-clear.exe")).graphicsAPIs == [.direct3D12])
        #expect(GameInspector.inspect(try fixture("console-hello.exe")).graphicsAPIs.isEmpty)
        #expect(PEImports.libraries(of: try fixture("console-hello.exe")).contains("kernel32.dll"))
    }

    @Test(arguments: [Data(), Data("MZ".utf8), Data([0x4D, 0x5A] + [UInt8](repeating: 0xFF, count: 8192))])
    func returnsNothingForFilesThatAreNotWindowsPrograms(_ bytes: Data) throws {
        let file = folder.appending(path: "Broken.exe")
        try bytes.write(to: file)
        #expect(PEImports.libraries(of: file).isEmpty)
        #expect(GameInspector.inspect(file).graphicsAPIs.isEmpty)
    }

    @Test func survivesAProgramWhoseHeaderPointsOutsideTheFile() throws {
        var bytes = try Data(contentsOf: try fixture("d3d11-triangle.exe"))
        bytes.replaceSubrange(0x3C..<0x40, with: [0xFF, 0xFF, 0xFF, 0x7F])
        let file = folder.appending(path: "Damaged.exe")
        try bytes.write(to: file)
        #expect(PEImports.libraries(of: file).isEmpty)
    }

    @Test func runsWiXInstallersSilentlyAndOthersAsTheyAre() throws {
        let installer = try fixture("fixture-installer.exe")
        #expect(PEImports.sectionNames(of: installer).contains(".text"))
        #expect(WindowsExecutableInspector.silentInstallArguments(for: installer).isEmpty)
        var bytes = try Data(contentsOf: installer)
        let section = try #require(bytes.range(of: Data(".text\0\0\0".utf8)))
        bytes.replaceSubrange(section, with: Data(".wixburn".utf8))
        let bundle = folder.appending(path: "Bundle.exe")
        try bytes.write(to: bundle)
        #expect(WindowsExecutableInspector.silentInstallArguments(for: bundle) == ["/quiet", "/norestart"])
    }

    @Test func recognisesUnityGamesAndReadsTheirPlayerLibrary() throws {
        try Data(contentsOf: try fixture("d3d11-triangle.exe")).write(to: folder.appending(path: "UnityPlayer.dll"))
        try Data(contentsOf: try fixture("console-hello.exe")).write(to: folder.appending(path: "Game.exe"))
        let inspection = GameInspector.inspect(folder.appending(path: "Game.exe"))
        #expect(inspection.engine == .unity)
        #expect(inspection.graphicsAPIs == [.direct3D11])
    }

    @Test func recognisesUnrealGamesThatShipTheDirect3D12Runtime() throws {
        let binaries = folder.appending(path: "Game/Binaries/Win64")
        try FileManager.default.createDirectory(
            at: binaries.appending(path: "D3D12"), withIntermediateDirectories: true)
        let program = binaries.appending(path: "Game-Win64-Shipping.exe")
        try Data(contentsOf: try fixture("d3d11-triangle.exe")).write(to: program)
        let inspection = GameInspector.inspect(program)
        #expect(inspection.engine == .unreal)
        #expect(inspection.graphicsAPIs == [.direct3D11, .direct3D12])
    }
}

struct GameSetupAdvisorTests {
    private static func inspection(_ apis: Set<GraphicsAPI>, dotNet: Bool = false, visualCPlusPlus: Bool = false)
        -> GameInspection
    {
        GameInspection(engine: nil, graphicsAPIs: apis, needsDotNet: dotNet, needsVisualCPlusPlus: visualCPlusPlus)
    }

    @Test func prefersDXMTWheneverTheGameCanUseDirect3D11() {
        let advice = GameSetupAdvisor.advice(
            for: Self.inspection([.direct3D9, .direct3D11, .direct3D12]), available: [.wined3d, .dxmt, .d3dmetal])
        #expect(advice.backend == .dxmt)
    }

    @Test func usesD3DMetalForDirect3D12OnlyGamesWhenAvailable() {
        #expect(
            GameSetupAdvisor.advice(for: Self.inspection([.direct3D12]), available: [.dxmt, .d3dmetal]).backend
                == .d3dmetal)
        #expect(
            GameSetupAdvisor.advice(for: Self.inspection([.direct3D12]), available: [.dxmt, .wined3d]).backend
                == .wined3d)
    }

    @Test(arguments: [Set<GraphicsAPI>([.direct3D9]), [.openGL], [.vulkan]])
    func usesWinesOwnGraphicsForOlderOrOtherInterfaces(_ apis: Set<GraphicsAPI>) {
        #expect(GameSetupAdvisor.advice(for: Self.inspection(apis), available: [.dxmt, .wined3d]).backend == .wined3d)
    }

    @Test func leavesTheChoiceAloneWhenNothingWasDetected() {
        #expect(GameSetupAdvisor.advice(for: Self.inspection([]), available: [.dxmt]).backend == nil)
    }

    @Test func asksForTheComponentsTheGameImports() {
        let advice = GameSetupAdvisor.advice(
            for: Self.inspection([.direct3D11], dotNet: true, visualCPlusPlus: true), available: [.dxmt])
        #expect(advice.components == [.vcrun2022, .wineMono])
    }
}
