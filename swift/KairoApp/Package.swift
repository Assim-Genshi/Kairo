// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "KairoApp",
    platforms: [
        .macOS(.v14),
    ],
    dependencies: [
        .package(path: "../KairoKit"),
    ],
    targets: [
        .executableTarget(
            name: "KairoApp",
            dependencies: [
                .product(name: "KairoKit", package: "KairoKit"),
            ],
            path: "Sources/KairoApp"
        ),
    ]
)
