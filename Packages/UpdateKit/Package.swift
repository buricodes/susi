// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "UpdateKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "UpdateKit", targets: ["UpdateKit"]),
        .executable(name: "update-signer", targets: ["UpdateSigner"]),
    ],
    dependencies: [
        .package(path: "../CoreModels"),
        .package(path: "../RuntimeKit"),
    ],
    targets: [
        .target(name: "UpdateKit", dependencies: ["CoreModels", "RuntimeKit"]),
        .executableTarget(name: "UpdateSigner", dependencies: ["UpdateKit"]),
        .testTarget(name: "UpdateKitTests", dependencies: ["UpdateKit"]),
    ]
)
