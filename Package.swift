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
        .binaryTarget(name: "CDuckDB", path: "build/CDuckDB.xcframework"),
        .target(
            name: "MarkLookCore",
            dependencies: [
                "CDuckDB",
                .product(name: "cmark-gfm", package: "swift-cmark"),
                .product(name: "cmark-gfm-extensions", package: "swift-cmark"),
            ],
            linkerSettings: [.linkedLibrary("c++")]
        ),
        .executableTarget(name: "marklook", dependencies: ["MarkLookCore"]),
        .testTarget(name: "MarkLookCoreTests", dependencies: ["MarkLookCore"], resources: [.copy("Fixtures")]),
    ]
)
