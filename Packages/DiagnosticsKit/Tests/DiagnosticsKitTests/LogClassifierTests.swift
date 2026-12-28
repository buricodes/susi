import CoreModels
import DiagnosticsKit
import Foundation
import Testing

struct LogClassifierTests {
    @Test(arguments: [
        ("wine: Unhandled page fault on read access to 0000000000000000", FailureCategory.crash),
        ("err:   CreateSwapChain: cross-process swapchain not supported yet", .configurationError),
        ("fixme:wgl:macdrv_surface_create DC for window 10074 of other process: not implemented", .configurationError),
        ("err:virtual:virtual_setup_exception stack overflow 1712 bytes addr 0x0", .knownIncompatibility),
        (
            "warn:  D3D11Resource(tex2d): Unknown interface query 9d8e1289-d7b3-465f-8126-250e349af85d",
            .configurationError
        ),
    ])
    func recognisesKnownProblems(line: String, category: FailureCategory) {
        #expect(LogClassifier.findings(in: "0024:fixme:ole:stub\n\(line)\n").map(\.category) == [category])
    }

    @Test func keepsTheNewestProblemLinesOnce() {
        let log =
            "fixme: quiet\n" + (0..<40).map { "err: \($0)\nerr: same\n" }.joined() + "wine: "
            + String(repeating: "x", count: 900)
        let lines = LogClassifier.problemLines(in: log)
        #expect(lines.count == 25)
        #expect(Set(lines).count == lines.count)
        #expect(!lines.contains("fixme: quiet"))
        #expect(lines.last?.count == 200)
    }

    @Test func namesEachMissingLibraryOnce() {
        let log = """
            0024:err:module:import_dll Library MSVCP140.dll (which is needed by L"C:\\\\Game\\\\Game.exe") not found
            0024:err:module:import_dll Library msvcp140.dll (which is needed by L"C:\\\\Game\\\\Engine.dll") not found
            0024:err:module:import_dll Library VCRUNTIME140.dll (which is needed by L"C:\\\\Game\\\\Game.exe") not found
            """
        #expect(
            LogClassifier.findings(in: log).map(\.summary) == [
                "The game needs msvcp140.dll, which is not installed.",
                "The game needs vcruntime140.dll, which is not installed.",
            ])
    }

    @Test func ignoresLibrariesOnlyWinesOwnFilesNeed() {
        let log = """
            0130:err:module:import_dll Library winegstreamer.dll \
            (which is needed by L"C:\\\\windows\\\\system32\\\\ir50_32.dll") not found
            """
        #expect(LogClassifier.findings(in: log).isEmpty)
    }

    @Test func findsNothingInAnOrdinaryLog() {
        let log = "0024:fixme:dwmapi:DwmGetWindowAttribute attribute 14 not implemented.\nerr:vulkan:vulkan_init_once\n"
        #expect(LogClassifier.findings(in: log).isEmpty)
    }

    @Test func readsNothingFromAMissingFile() {
        #expect(LogClassifier.findings(inLogAt: URL(filePath: "/nonexistent/stderr.log")).isEmpty)
    }
}
