// swift-tools-version: 5.10
import PackageDescription

let macOSLinkerSettings: [LinkerSetting] = [
    .linkedFramework("AppKit"),
    .linkedFramework("Foundation"),
    .linkedFramework("QuartzCore"),
]

let package = Package(
    name: "KairoKit",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "KairoKit",
            targets: ["KairoKit"]
        ),
    ],
    targets: [
        .binaryTarget(
            name: "KairoCoreFFI",
            path: "Artifacts/KairoCore.xcframework"
        ),
        .target(
            name: "KairoCoreBindings",
            dependencies: ["KairoCoreFFI"],
            path: "Sources/KairoCoreBindings",
            linkerSettings: macOSLinkerSettings
        ),
        .target(
            name: "KairoKit",
            dependencies: ["KairoCoreBindings", "KairoCoreFFI"],
            path: "Sources/KairoKit",
            linkerSettings: macOSLinkerSettings
        ),
        .testTarget(
            name: "KairoKitTests",
            dependencies: ["KairoKit"],
            path: "Tests/KairoKitTests"
        ),
    ]
)
