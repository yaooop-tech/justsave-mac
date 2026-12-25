// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "JustSave",
    platforms: [.macOS("26.0")],
    products: [.executable(name: "JustSave", targets: ["JustSave"])],
    targets: [
        .target(name: "MediaCore"),
        .executableTarget(name: "JustSave", dependencies: ["MediaCore"]),
        .testTarget(name: "MediaCoreTests", dependencies: ["MediaCore"]),
        .testTarget(name: "QueueTests", dependencies: ["JustSave", "MediaCore"])
    ],
    swiftLanguageModes: [.v5]
)
