// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "SayrStudio",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "SayrStudio", targets: ["SayrStudio"])
    ],
    targets: [
        .executableTarget(
            name: "SayrStudio",
            path: "Sources/SayrStudio",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("CoreMIDI"),
                .linkedFramework("CoreBluetooth"),
                .linkedFramework("Network")
            ]
        )
    ]
)
