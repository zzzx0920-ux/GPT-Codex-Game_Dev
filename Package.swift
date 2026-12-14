// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "BeuriFaceCore",
    products: [.library(name: "BeuriFaceCore", targets: ["BeuriFaceCore"])],
    targets: [
        .target(name: "BeuriFaceCore", path: "Core"),
        .testTarget(name: "BeuriFaceCoreTests", dependencies: ["BeuriFaceCore"], path: "Tests")
    ]
)
