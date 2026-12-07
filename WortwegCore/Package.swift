// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "WortwegCore",
    defaultLocalization: "id",
    platforms: [.iOS("27.0"), .macOS("27.0")],
    products: [
        .library(name: "WortwegCore", targets: ["WortwegCore"])
    ],
    targets: [
        .target(name: "WortwegCore", resources: [.copy("Resources/a1"), .copy("Resources/units"), .process("Resources/Localizable.xcstrings")]),
        .testTarget(name: "WortwegCoreTests", dependencies: ["WortwegCore"]),
    ]
)
