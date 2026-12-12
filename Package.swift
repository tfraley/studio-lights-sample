// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "StudioLightsSample",
    products: [
        .library(name: "LightingCore", targets: ["LightingCore"]),
        .executable(name: "studio-lights-demo", targets: ["LightingDemo"])
    ],
    targets: [
        .target(name: "LightingCore"),
        .executableTarget(name: "LightingDemo", dependencies: ["LightingCore"]),
        .testTarget(name: "LightingCoreTests", dependencies: ["LightingCore"])
    ]
)
