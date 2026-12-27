import Foundation
import Security

public struct D3DMetalImporter: Sendable {
    static let diskImageTool = URL(filePath: "/usr/bin/hdiutil")
    static let redistributablesFolder = "redist/lib"
    static let appleRequirement = #"anchor apple and identifier "com.apple.D3DMetal""#
    static let toolTimeout = Duration.seconds(120)

    private let runner: any ProcessRunner
    private let verifyFramework: @Sendable (URL) throws -> Void

    public init(
        runner: any ProcessRunner = FoundationProcessRunner(),
        verifyFramework: @escaping @Sendable (URL) throws -> Void = D3DMetalImporter.verifyAppleSignature
    ) {
        self.runner = runner
        self.verifyFramework = verifyFramework
    }

    public func importLibraries(from diskImage: URL, into folder: URL) async throws -> D3DMetalLibraries {
        let mountPoint = FileManager.default.temporaryDirectory.appending(path: "susi-d3dmetal-\(UUID().uuidString)")
        try await run([
            "attach", "-readonly", "-nobrowse", "-noautoopen", "-mountpoint", mountPoint.path, diskImage.path,
        ])
        do {
            let libraries = try copyLibraries(from: mountPoint, into: folder)
            try await detach(mountPoint)
            return libraries
        } catch {
            try? await detach(mountPoint)
            throw error
        }
    }

    func copyLibraries(from mountPoint: URL, into folder: URL) throws -> D3DMetalLibraries {
        let source = mountPoint.appending(path: Self.redistributablesFolder, directoryHint: .isDirectory)
        try verifyFramework(
            source.appending(path: "\(D3DMetalLibraries.externalFolder)/\(D3DMetalLibraries.frameworkName)"))
        let staging = folder.deletingLastPathComponent().appending(
            path: ".\(folder.lastPathComponent)-\(UUID().uuidString)")
        do {
            for path in D3DMetalLibraries.requiredRelativePaths {
                try copy(source.appending(path: path), to: staging.appending(path: path))
            }
            for (path, name) in D3DMetalLibraries.dlssRelativePaths
            where FileManager.default.fileExists(atPath: source.appending(path: path).path) {
                try copy(source.appending(path: path), to: staging.appending(path: name))
            }
            try copy(
                mountPoint.appending(path: D3DMetalLibraries.licenceName),
                to: staging.appending(path: D3DMetalLibraries.licenceName))
            if FileManager.default.fileExists(atPath: folder.path) {
                try FileManager.default.removeItem(at: folder)
            }
            try FileManager.default.moveItem(at: staging, to: folder)
        } catch {
            try? FileManager.default.removeItem(at: staging)
            throw RuntimeError.d3dmetalImportFailed(reason: "\(error)")
        }
        return D3DMetalLibraries(folder: folder)
    }

    private func copy(_ source: URL, to destination: URL) throws {
        try FileManager.default.createDirectory(
            at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: source, to: destination)
    }

    private func detach(_ mountPoint: URL) async throws {
        try await run(["detach", mountPoint.path])
    }

    private func run(_ arguments: [String]) async throws {
        let result = try await runner.run(
            ProcessCommand(executable: Self.diskImageTool, arguments: arguments), timeout: Self.toolTimeout)
        guard result.exitCode == 0 else {
            throw RuntimeError.d3dmetalImportFailed(
                reason: "hdiutil \(arguments.first ?? "") exited with \(result.exitCode): \(result.standardError)")
        }
    }

    public static func verifyAppleSignature(of framework: URL) throws {
        var code: SecStaticCode?
        var requirement: SecRequirement?
        guard SecStaticCodeCreateWithPath(framework as CFURL, [], &code) == errSecSuccess, let code,
            SecRequirementCreateWithString(appleRequirement as CFString, [], &requirement) == errSecSuccess,
            let requirement
        else {
            throw RuntimeError.d3dmetalImportFailed(reason: "No code signature at \(framework.path)")
        }
        let status = SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSCheckAllArchitectures), requirement)
        guard status == errSecSuccess else {
            throw RuntimeError.d3dmetalImportFailed(
                reason: "\(framework.lastPathComponent) is not signed by Apple (\(status))")
        }
    }
}
