// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PrefixKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "PrefixKit", targets: ["PrefixKit"])
    ],
    dependencies: [
        .package(path: "../CoreModels"),
        .package(path: "../PersistenceKit"),
        .package(path: "../RuntimeKit"),
    ],
    targets: [
        .target(name: "PrefixKit", dependencies: ["CoreModels", "PersistenceKit", "RuntimeKit"]),
        .testTarget(name: "PrefixKitTests", dependencies: ["PrefixKit"]),
    ]
)
