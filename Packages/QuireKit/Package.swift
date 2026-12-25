// swift-tools-version: 6.2
// QuireKit holds almost all of the app's code, one target per module of docs/spec/architecture.md §2.
// Dependency rule: Features → (DesignSystem, Sync, Transfers, Session, Store, API) → Core.
// Core imports only Foundation.
import PackageDescription

let strict: [SwiftSetting] = [
    .treatAllWarnings(as: .error)
]

let package = Package(
    name: "QuireKit",
    defaultLocalization: "en",
    // macOS is declared only so `swift test` runs the pure targets on the host; the product is iPhone-only.
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(
            name: "QuireKit",
            targets: [
                "QuireAPI", "QuireCore", "QuireStore", "QuireSession", "QuireTransfers", "QuireSync", "QuirePush",
                "QuireDesignSystem", "QuireFeatures",
            ]
        ),
        .library(name: "QuireTestSupport", targets: ["QuireTestSupport"]),
    ],
    // Every third-party dependency of docs/spec/architecture.md §1, declared once and pinned by Package.resolved.
    // Adding or bumping one is an exclusive change (see AGENTS.md "Shared files").
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "7.12.1"),
        .package(url: "https://github.com/apple/swift-openapi-runtime.git", from: "1.13.4"),
        .package(url: "https://github.com/apple/swift-openapi-urlsession.git", from: "1.4.0"),
        .package(url: "https://github.com/swiftlang/swift-markdown.git", from: "0.9.0"),
        .package(url: "https://github.com/mgriebling/SwiftMath.git", from: "1.8.1"),
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing.git", from: "1.19.7"),
        .package(url: "https://github.com/swhitty/FlyingFox.git", from: "0.29.0"),
    ],
    targets: [
        .target(name: "QuireCore", swiftSettings: strict),
        .target(
            name: "QuireAPI",
            dependencies: [
                "QuireCore",
                .product(name: "OpenAPIRuntime", package: "swift-openapi-runtime"),
                .product(name: "OpenAPIURLSession", package: "swift-openapi-urlsession"),
            ],
            // The vendored contract is test input, not app content: tests read it through QuireTestSupport.
            exclude: ["Contract"],
            swiftSettings: strict
        ),
        .target(
            name: "QuireStore",
            dependencies: ["QuireCore", .product(name: "GRDB", package: "GRDB.swift")],
            swiftSettings: strict
        ),
        .target(name: "QuireSession", dependencies: ["QuireCore"], swiftSettings: strict),
        .target(name: "QuireTransfers", dependencies: ["QuireCore"], swiftSettings: strict),
        .target(
            name: "QuireSync",
            dependencies: ["QuireCore", "QuireAPI", "QuireStore", "QuireTransfers"],
            swiftSettings: strict
        ),
        .target(name: "QuirePush", dependencies: ["QuireCore"], swiftSettings: strict),
        .target(
            name: "QuireDesignSystem",
            dependencies: [
                .product(name: "Markdown", package: "swift-markdown"),
                .product(name: "SwiftMath", package: "SwiftMath"),
            ],
            // Literata and its OFL licence text, registered at run time by `ReadingFont`.
            resources: [.process("Resources")],
            swiftSettings: strict
        ),
        .target(
            name: "QuireFeatures",
            dependencies: [
                "QuireCore", "QuireAPI", "QuireStore", "QuireSession", "QuireTransfers", "QuireSync",
                "QuireDesignSystem",
            ],
            swiftSettings: strict
        ),
        // Test-only code: fixture loader, fakes, and the FlyingFox fixture server used by QuireUITests.
        .target(
            name: "QuireTestSupport",
            dependencies: ["QuireCore", "QuireAPI", .product(name: "FlyingFox", package: "FlyingFox")],
            // `Contract` is a symlink to Sources/QuireAPI/Contract, bundled so tests read it on the Simulator too.
            resources: [.copy("Contract")],
            swiftSettings: strict
        ),

        .testTarget(name: "QuireCoreTests", dependencies: ["QuireCore"], swiftSettings: strict),
        .testTarget(
            name: "QuireAPITests",
            dependencies: ["QuireAPI", "QuireCore", "QuireTestSupport"],
            swiftSettings: strict
        ),
        .testTarget(name: "QuireStoreTests", dependencies: ["QuireStore"], swiftSettings: strict),
        .testTarget(name: "QuireSessionTests", dependencies: ["QuireSession"], swiftSettings: strict),
        .testTarget(name: "QuireTransfersTests", dependencies: ["QuireTransfers"], swiftSettings: strict),
        .testTarget(name: "QuireSyncTests", dependencies: ["QuireSync"], swiftSettings: strict),
        .testTarget(name: "QuirePushTests", dependencies: ["QuirePush"], swiftSettings: strict),
        .testTarget(
            name: "QuireDesignSystemTests",
            dependencies: [
                "QuireDesignSystem", .product(name: "SnapshotTesting", package: "swift-snapshot-testing"),
            ],
            swiftSettings: strict
        ),
        .testTarget(name: "QuireFeaturesTests", dependencies: ["QuireFeatures"], swiftSettings: strict),
        .testTarget(name: "QuireTestSupportTests", dependencies: ["QuireTestSupport"], swiftSettings: strict),
    ],
    swiftLanguageModes: [.v6]
)
