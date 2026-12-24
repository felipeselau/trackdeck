// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Orla",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "Orla", targets: ["Orla"])],
    targets: [
        .target(name: "OrlaCore"),
        .target(name: "OrlaSystem", dependencies: ["OrlaCore"]),
        .executableTarget(name: "Orla", dependencies: ["OrlaCore", "OrlaSystem"]),
        .testTarget(name: "OrlaCoreTests", dependencies: ["OrlaCore"]),
        .testTarget(name: "OrlaSystemTests", dependencies: ["OrlaSystem"]),
        .testTarget(name: "OrlaTests", dependencies: ["Orla", "OrlaCore", "OrlaSystem"]),
    ],
    swiftLanguageModes: [.v5]
)
