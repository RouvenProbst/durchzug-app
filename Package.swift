// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "P01",
    platforms: [.macOS(.v14), .iOS(.v17)],
    targets: [
        .target(name: "ProgressCore", path: "P01/Core"),
        .testTarget(name: "ProgressCoreTests", dependencies: ["ProgressCore"], path: "P01Tests")
    ]
)