import AVFoundation
import CoreVideo
import Foundation

let width = 320
let height = 240
let framesPerSecond: Int32 = 30
let frameCount = 60

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(64)
}

func makeFrame(index: Int, pool: CVPixelBufferPool) -> CVPixelBuffer {
    var buffer: CVPixelBuffer?
    guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess, let frame = buffer else {
        fail("Could not create a video frame")
    }
    CVPixelBufferLockBaseAddress(frame, [])
    defer { CVPixelBufferUnlockBaseAddress(frame, []) }
    guard let base = CVPixelBufferGetBaseAddress(frame) else {
        fail("Could not write a video frame")
    }
    let bytesPerRow = CVPixelBufferGetBytesPerRow(frame)
    let pixels = base.assumingMemoryBound(to: UInt8.self)
    let shade = UInt8(index * 255 / frameCount)
    for row in 0..<height {
        for column in 0..<width {
            let offset = row * bytesPerRow + column * 4
            pixels[offset] = shade
            pixels[offset + 1] = UInt8(column * 255 / width)
            pixels[offset + 2] = UInt8(row * 255 / height)
            pixels[offset + 3] = 255
        }
    }
    return frame
}

guard CommandLine.arguments.count == 2 else {
    fail("Usage: swift make-test-video.swift <output.mp4>")
}
let output = URL(fileURLWithPath: CommandLine.arguments[1])
try? FileManager.default.removeItem(at: output)

guard let writer = try? AVAssetWriter(outputURL: output, fileType: .mp4) else {
    fail("Could not create \(output.path)")
}
let input = AVAssetWriterInput(
    mediaType: .video,
    outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height])
let adaptor = AVAssetWriterInputPixelBufferAdaptor(
    assetWriterInput: input,
    sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height,
    ])
writer.add(input)
guard writer.startWriting() else {
    fail("Could not start writing: \(String(describing: writer.error))")
}
writer.startSession(atSourceTime: .zero)
guard let pool = adaptor.pixelBufferPool else {
    fail("Could not create a frame pool")
}
for index in 0..<frameCount {
    while !input.isReadyForMoreMediaData {
        Thread.sleep(forTimeInterval: 0.01)
    }
    let time = CMTime(value: CMTimeValue(index), timescale: framesPerSecond)
    guard adaptor.append(makeFrame(index: index, pool: pool), withPresentationTime: time) else {
        fail("Could not add frame \(index): \(String(describing: writer.error))")
    }
}
input.markAsFinished()
let finished = DispatchSemaphore(value: 0)
writer.finishWriting { finished.signal() }
finished.wait()
guard writer.status == .completed else {
    fail("Could not finish \(output.path): \(String(describing: writer.error))")
}
print("Wrote \(output.path)")
