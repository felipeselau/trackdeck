// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Trackdeck",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "Trackdeck", targets: ["Trackdeck"])],
    targets: [
        .target(name: "TrackdeckCore"),
        .target(name: "TrackdeckSystem", dependencies: ["TrackdeckCore"]),
        .executableTarget(name: "Trackdeck", dependencies: ["TrackdeckCore", "TrackdeckSystem"]),
        .testTarget(name: "TrackdeckCoreTests", dependencies: ["TrackdeckCore"]),
        .testTarget(name: "TrackdeckSystemTests", dependencies: ["TrackdeckSystem"]),
        .testTarget(name: "TrackdeckTests", dependencies: ["Trackdeck", "TrackdeckCore", "TrackdeckSystem"]),
    ],
    swiftLanguageModes: [.v5]
)
