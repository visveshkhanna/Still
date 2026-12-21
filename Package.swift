// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Still",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "StillCore"),
        .executableTarget(name: "Still", dependencies: ["StillCore"], resources: [.process("Artwork")]),
        .testTarget(name: "StillCoreTests", dependencies: ["StillCore", "Still"])
    ]
)
