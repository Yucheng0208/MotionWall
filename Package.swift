// swift-tools-version:5.9
import PackageDescription

var products: [Product] = [.library(name: "MotionWallCore", targets: ["MotionWallCore"])]
var targets: [Target] = [
    // Foundation only: builds and tests on any platform.
    .target(name: "MotionWallCore"),
    .testTarget(name: "MotionWallCoreTests", dependencies: ["MotionWallCore"]),
]

#if os(macOS)
products.append(.executable(name: "MotionWall", targets: ["MotionWall"]))
targets.append(.executableTarget(name: "MotionWall", dependencies: ["MotionWallCore"]))
#endif

let package = Package(name: "MotionWall", platforms: [.macOS(.v14)], products: products, targets: targets)
