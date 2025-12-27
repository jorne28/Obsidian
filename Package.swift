// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Constellations",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "Constellations",
            targets: ["Constellations"]
        )
    ],
    dependencies: [
        // Add Yams for YAML parsing
        .package(url: "https://github.com/jpsim/Yams.git", from: "5.0.0")
    ],
    targets: [
        .executableTarget(
            name: "Constellations",
            dependencies: ["Yams"],
            path: "Sources/Constellations",
            resources: [
                .process("Resources")
            ]
        )
    ]
)
