// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MarkLook",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "MarkLookCore", targets: ["MarkLookCore"]),
        .executable(name: "marklook", targets: ["marklook"]),
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-cmark.git", branch: "gfm"),
    ],
    targets: [
        .target(
            name: "MarkLookCore",
            dependencies: [
                .product(name: "cmark-gfm", package: "swift-cmark"),
                .product(name: "cmark-gfm-extensions", package: "swift-cmark"),
            ]
        ),
        .executableTarget(name: "marklook", dependencies: ["MarkLookCore"]),
        .testTarget(name: "MarkLookCoreTests", dependencies: ["MarkLookCore"], resources: [.copy("Fixtures")]),
    ]
)
