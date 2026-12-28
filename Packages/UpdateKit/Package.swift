// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "UpdateKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "UpdateKit", targets: ["UpdateKit"])
    ],
    dependencies: [
        .package(path: "../CoreModels"),
        .package(path: "../RuntimeKit"),
    ],
    targets: [
        .target(name: "UpdateKit", dependencies: ["CoreModels", "RuntimeKit"]),
        .testTarget(name: "UpdateKitTests", dependencies: ["UpdateKit"]),
    ]
)
