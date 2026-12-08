// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "wipelock",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "WipelockCore"),
        .executableTarget(name: "wipelock", dependencies: ["WipelockCore"]),
        .testTarget(name: "WipelockCoreTests", dependencies: ["WipelockCore"]),
    ]
)
