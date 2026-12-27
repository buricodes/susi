// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LaunchKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "LaunchKit", targets: ["LaunchKit"])
    ],
    dependencies: [
        .package(path: "../CoreModels"),
        .package(path: "../DiagnosticsKit"),
        .package(path: "../PersistenceKit"),
        .package(path: "../PrefixKit"),
        .package(path: "../ProfileKit"),
        .package(path: "../RuntimeKit"),
    ],
    targets: [
        .target(
            name: "LaunchKit",
            dependencies: ["CoreModels", "DiagnosticsKit", "PersistenceKit", "PrefixKit", "ProfileKit", "RuntimeKit"]),
        .testTarget(name: "LaunchKitTests", dependencies: ["LaunchKit"]),
    ]
)
