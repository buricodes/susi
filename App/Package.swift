// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Susi",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(path: "../Packages/LibraryFeature")
    ],
    targets: [
        .executableTarget(name: "Susi", dependencies: ["LibraryFeature"])
    ]
)
