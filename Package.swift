// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MMDrawerController",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "MMDrawerController", targets: ["MMDrawerController"])
    ],
    targets: [
        .target(name: "MMDrawerController", path: "Sources/MMDrawerController"),
        .testTarget(
            name: "MMDrawerControllerTests",
            dependencies: ["MMDrawerController"],
            path: "Tests/MMDrawerControllerTests",
            resources: [.process("Resources")]
        )
    ],
    swiftLanguageVersions: [.v5]
)
