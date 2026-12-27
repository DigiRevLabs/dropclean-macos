// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "DropClean",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "DropClean", targets: ["DropClean"]),
        .library(name: "DropCleanCore", targets: ["DropCleanCore"])
    ],
    targets: [
        .target(
            name: "DropCleanCore",
            path: "Sources/DropCleanCore"
        ),
        .executableTarget(
            name: "DropClean",
            dependencies: ["DropCleanCore"],
            path: "Sources/DropClean"
        ),
        .testTarget(
            name: "DropCleanCoreTests",
            dependencies: ["DropCleanCore"],
            path: "Tests/DropCleanCoreTests"
        )
    ]
)
