// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LibraryFeature",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "LibraryFeature", targets: ["LibraryFeature"])
    ],
    dependencies: [
        .package(path: "../CoreModels"),
        .package(path: "../DiagnosticsKit"),
        .package(path: "../LaunchKit"),
        .package(path: "../PersistenceKit"),
        .package(path: "../PrefixKit"),
        .package(path: "../ProfileKit"),
        .package(path: "../RuntimeKit"),
        .package(path: "../UpdateKit"),
    ],
    targets: [
        .target(
            name: "LibraryFeature",
            dependencies: [
                "CoreModels", "DiagnosticsKit", "LaunchKit", "PersistenceKit", "PrefixKit", "ProfileKit", "RuntimeKit",
                "UpdateKit",
            ]),
        .testTarget(name: "LibraryFeatureTests", dependencies: ["LibraryFeature"]),
    ]
)
