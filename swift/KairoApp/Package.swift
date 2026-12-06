// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "KairoApp",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "KairoTokens",
            targets: ["KairoTokens"]
        ),
        .library(
            name: "KairoDesignSystem",
            targets: ["KairoDesignSystem"]
        ),
        .library(
            name: "KairoFeatures",
            targets: ["KairoFeatures"]
        ),
        .executable(
            name: "KairoApp",
            targets: ["KairoApp"]
        ),
    ],
    dependencies: [
        .package(path: "../KairoKit"),
        .package(url: "https://github.com/kubai087/kubai-icons-swift", from: "0.21.0"),
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "2.0.0"),
    ],
    targets: [
        .target(
            name: "KairoTokens",
            path: "Sources/KairoDesignSystem/Tokens"
        ),
        .target(
            name: "KairoDesignSystem",
            dependencies: [
                "KairoTokens",
                .product(name: "KubaiIcons", package: "kubai-icons-swift"),
                .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts"),
            ],
            path: "Sources/KairoDesignSystem",
            exclude: ["Tokens"],
            resources: [
                .copy("Resources/Assets"),
            ]
        ),
        .target(
            name: "KairoFeatures",
            dependencies: [
                "KairoDesignSystem",
                .product(name: "KairoKit", package: "KairoKit"),
                .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts"),
            ],
            path: "Sources/KairoFeatures"
        ),
        .executableTarget(
            name: "KairoApp",
            dependencies: [
                "KairoFeatures",
                "KairoDesignSystem",
                .product(name: "KairoKit", package: "KairoKit"),
                .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts"),
            ],
            path: "Sources/KairoApp"
        ),
        .testTarget(
            name: "KairoDesignSystemTests",
            dependencies: ["KairoDesignSystem"],
            path: "Tests/KairoDesignSystemTests"
        ),
        .testTarget(
            name: "KairoFeaturesTests",
            dependencies: ["KairoFeatures", "KairoDesignSystem"],
            path: "Tests/KairoFeaturesTests"
        ),
    ]
)
