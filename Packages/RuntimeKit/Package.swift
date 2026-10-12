// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RuntimeKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "RuntimeKit", targets: ["RuntimeKit"])
    ],
    dependencies: [
        .package(path: "../CoreModels")
    ],
    targets: [
        .target(name: "RuntimeKit", dependencies: ["CoreModels"]),
        .testTarget(name: "RuntimeKitTests", dependencies: ["RuntimeKit"]),
    ]
)
