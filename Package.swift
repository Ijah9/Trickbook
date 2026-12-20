// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Trickbook",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "TrickCore", targets: ["TrickCore"]),
        .executable(name: "Trickbook", targets: ["TrickbookApp"]),
    ],
    dependencies: [
        .package(path: "Vendor/SwiftMath"),
    ],
    targets: [
        .target(
            name: "TrickCore",
            resources: [.copy("Seed")]
        ),
        .executableTarget(
            name: "TrickbookApp",
            dependencies: [
                "TrickCore",
                .product(name: "SwiftMath", package: "SwiftMath"),
            ]
        ),
        .executableTarget(
            name: "TrickbookCheck",
            dependencies: ["TrickCore"]
        ),
    ]
)
