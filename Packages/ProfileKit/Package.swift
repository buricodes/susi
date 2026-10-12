// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ProfileKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "ProfileKit", targets: ["ProfileKit"])
    ],
    dependencies: [
        .package(path: "../CoreModels")
    ],
    targets: [
        .target(name: "ProfileKit", dependencies: ["CoreModels"]),
        .testTarget(name: "ProfileKitTests", dependencies: ["ProfileKit"]),
    ]
)
