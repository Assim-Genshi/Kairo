// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "KairoIconBake",
    platforms: [
        .macOS(.v14),
    ],
    dependencies: [
        .package(url: "https://github.com/kubai087/kubai-icons-swift", from: "0.21.0"),
    ],
    targets: [
        .executableTarget(
            name: "icon-bake",
            dependencies: [
                .product(name: "KubaiIcons", package: "kubai-icons-swift"),
            ],
            path: "Sources/IconBake"
        ),
    ]
)
