// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DiagnosticsKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "DiagnosticsKit", targets: ["DiagnosticsKit"])
    ],
    dependencies: [
        .package(path: "../CoreModels")
    ],
    targets: [
        .target(name: "DiagnosticsKit", dependencies: ["CoreModels"]),
        .testTarget(name: "DiagnosticsKitTests", dependencies: ["DiagnosticsKit"]),
    ]
)
