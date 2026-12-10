// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "FantasticMediaCompressor",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "FantasticMediaCompressor", path: "Sources/FantasticMediaCompressor")
    ]
)
