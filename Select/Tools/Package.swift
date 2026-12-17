// swift-tools-version: 6.2

import PackageDescription

/// Select fork checks. Lives apart from the upstream `Tools` package so nothing upstream changes.
let package = Package(
    name: "SelectTools",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .executable(name: "check-upstream-edits", targets: ["CheckUpstreamEdits"]),
        .executable(name: "conflict-check", targets: ["ConflictCheck"]),
        .executable(name: "drift-report", targets: ["DriftReport"]),
        .executable(name: "generate-replaced-views", targets: ["GenerateReplacedViews"]),
        .executable(name: "check-test-matrix", targets: ["CheckTestMatrix"]),
        .executable(name: "figma-coverage-check", targets: ["FigmaCoverageCheck"]),
        .executable(name: "coverage-report", targets: ["CoverageReport"]),
        .executable(name: "generate-tokens", targets: ["GenerateTokens"]),
        .executable(name: "generate-contract-examples", targets: ["GenerateContractExamples"])
    ],
    dependencies: [
        // Same versions as the upstream Tools package, so they come from the local SwiftPM cache.
        .package(url: "https://github.com/apple/swift-argument-parser", exact: "1.8.2"),
        .package(url: "https://github.com/jpsim/Yams", exact: "6.2.2")
    ],
    targets: [
        .target(name: "SelectToolsKit",
                dependencies: [.product(name: "Yams", package: "Yams")]),
        .executableTarget(name: "CheckUpstreamEdits",
                          dependencies: ["SelectToolsKit",
                                         .product(name: "ArgumentParser", package: "swift-argument-parser")]),
        .executableTarget(name: "ConflictCheck",
                          dependencies: ["SelectToolsKit",
                                         .product(name: "ArgumentParser", package: "swift-argument-parser")]),
        .executableTarget(name: "DriftReport",
                          dependencies: ["SelectToolsKit",
                                         .product(name: "ArgumentParser", package: "swift-argument-parser")]),
        .executableTarget(name: "GenerateReplacedViews",
                          dependencies: ["SelectToolsKit",
                                         .product(name: "ArgumentParser", package: "swift-argument-parser")]),
        .executableTarget(name: "CheckTestMatrix",
                          dependencies: ["SelectToolsKit",
                                         .product(name: "ArgumentParser", package: "swift-argument-parser")]),
        .executableTarget(name: "FigmaCoverageCheck",
                          dependencies: ["SelectToolsKit",
                                         .product(name: "ArgumentParser", package: "swift-argument-parser")]),
        .executableTarget(name: "CoverageReport",
                          dependencies: ["SelectToolsKit",
                                         .product(name: "ArgumentParser", package: "swift-argument-parser")]),
        .executableTarget(name: "GenerateTokens",
                          dependencies: ["SelectToolsKit",
                                         .product(name: "ArgumentParser", package: "swift-argument-parser")]),
        .executableTarget(name: "GenerateContractExamples",
                          dependencies: ["SelectToolsKit",
                                         .product(name: "ArgumentParser", package: "swift-argument-parser")]),
        .testTarget(name: "SelectToolsKitTests",
                    dependencies: ["SelectToolsKit"])
    ]
)
