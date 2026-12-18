// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "g300s",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "g300s", targets: ["g300s"]),
        .executable(name: "G300sApp", targets: ["G300sApp"]),
    ],
    targets: [
        // Pure protocol logic (no device access) so it can be unit tested.
        .target(name: "G300sCore"),
        // IOKit device access + backups/write-verify, shared by CLI and app.
        .target(
            name: "G300sHID",
            dependencies: ["G300sCore"],
            linkerSettings: [.linkedFramework("IOKit"), .linkedFramework("CoreFoundation")]
        ),
        // CLI.
        .executableTarget(name: "g300s", dependencies: ["G300sCore", "G300sHID"]),
        // SwiftUI app (bundled by scripts/build-app.sh).
        .executableTarget(
            name: "G300sApp",
            dependencies: ["G300sCore", "G300sHID"],
            linkerSettings: [.linkedFramework("AppKit"), .linkedFramework("SwiftUI")]
        ),
        .testTarget(name: "G300sCoreTests", dependencies: ["G300sCore"]),
    ]
)
