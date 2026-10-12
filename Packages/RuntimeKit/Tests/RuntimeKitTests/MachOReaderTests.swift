import Foundation
import Testing

@testable import RuntimeKit

struct MachOReaderTests {
    @Test func readsThinIntelBinaries() {
        #expect(
            MachOReader.architectures(inHeader: Data([0xCF, 0xFA, 0xED, 0xFE, 0x07, 0x00, 0x00, 0x01])) == [.intel])
    }

    @Test func readsThinAppleSiliconBinaries() {
        #expect(
            MachOReader.architectures(inHeader: Data([0xCF, 0xFA, 0xED, 0xFE, 0x0C, 0x00, 0x00, 0x01])) == [
                .appleSilicon
            ])
    }

    @Test func readsUniversalBinaries() {
        var header: [UInt8] = [0xCA, 0xFE, 0xBA, 0xBE, 0x00, 0x00, 0x00, 0x02]
        header += [0x01, 0x00, 0x00, 0x07] + Array(repeating: 0, count: 16)
        header += [0x01, 0x00, 0x00, 0x0C] + Array(repeating: 0, count: 16)
        #expect(MachOReader.architectures(inHeader: Data(header)) == [.intel, .appleSilicon])
    }

    @Test(arguments: [Data(), Data("#!/bin/bash\n".utf8), Data([0xCA, 0xFE, 0xBA, 0xBE, 0x00, 0x00, 0x00, 0x09])])
    func returnsNothingForOtherFiles(header: Data) {
        #expect(MachOReader.architectures(inHeader: header).isEmpty)
    }
}
