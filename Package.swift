// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PokerSolverMetal",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "poker-solver",
            targets: ["PokerSolverMetal"]
        )
    ],
    targets: [
        .executableTarget(
            name: "PokerSolverMetal",
            dependencies: [],
            path: "Sources",
            resources: [
                .process("Shaders.metal")
            ],
            swiftSettings: [
                .unsafeFlags(["-parse-as-library"])
            ]
        ),
        .testTarget(
            name: "PokerSolverTests",
            dependencies: ["PokerSolverMetal"],
            path: "Tests/PokerSolverTests"
        )
    ]
)
