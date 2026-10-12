// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PersistenceKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "PersistenceKit", targets: ["PersistenceKit"])
    ],
    dependencies: [
        .package(path: "../CoreModels")
    ],
    targets: [
        .target(name: "PersistenceKit", dependencies: ["CoreModels"]),
        .testTarget(name: "PersistenceKitTests", dependencies: ["PersistenceKit"]),
    ]
)
