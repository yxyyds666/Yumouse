// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Yumouse",
    platforms: [
        .macOS(.v26)
    ],
    products: [
        .executable(name: "YumouseApp", targets: ["YumouseApp"]),
        .library(name: "YumouseCore", targets: ["YumouseCore"]),
        .executable(name: "YumouseHelper", targets: ["YumouseHelper"])
    ],
    targets: [
        .executableTarget(name: "YumouseApp", dependencies: ["YumouseCore"]),
        .target(name: "YumouseCore", dependencies: []),
        .executableTarget(name: "YumouseHelper", dependencies: ["YumouseCore"]),
        .testTarget(name: "YumouseCoreTests", dependencies: ["YumouseCore"])
    ]
)
