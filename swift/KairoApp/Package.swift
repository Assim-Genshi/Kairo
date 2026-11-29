// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "KairoApp",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "KairoDesignSystem",
            targets: ["KairoDesignSystem"]
        ),
        .executable(
            name: "KairoApp",
            targets: ["KairoApp"]
        ),
    ],
    dependencies: [
        .package(path: "../KairoKit"),
    ],
    targets: [
        .target(
            name: "KairoDesignSystem",
            path: "Sources/KairoDesignSystem",
            resources: [
                .process("Resources"),
            ]
        ),
        .executableTarget(
            name: "KairoApp",
            dependencies: [
                "KairoDesignSystem",
                .product(name: "KairoKit", package: "KairoKit"),
            ],
            path: "Sources/KairoApp"
        ),
        .testTarget(
            name: "KairoDesignSystemTests",
            dependencies: ["KairoDesignSystem"],
            path: "Tests/KairoDesignSystemTests"
        ),
    ]
)
