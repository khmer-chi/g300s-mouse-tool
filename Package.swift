// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "g300s",
    platforms: [.macOS(.v12)],
    products: [
        .executable(name: "g300s", targets: ["g300s"]),
    ],
    targets: [
        // Pure protocol logic (no device access) so it can be unit tested.
        .target(name: "G300sCore"),
        // CLI + IOKit device access.
        .executableTarget(
            name: "g300s",
            dependencies: ["G300sCore"],
            linkerSettings: [.linkedFramework("IOKit"), .linkedFramework("CoreFoundation")]
        ),
        .testTarget(name: "G300sCoreTests", dependencies: ["G300sCore"]),
    ]
)
