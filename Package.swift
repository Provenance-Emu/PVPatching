// swift-tools-version: 6.0
import Foundation
import PackageDescription

// The release workflow stamps this declaration on the tagged commit.
let binaryRelease: (version: String, checksums: [String: String])? = ("1.0.0", ["PVPatching": "3a236243951dead73fa55929a0390b61d778c27b22448a5930643bc22fdb2715"])
let environment = ProcessInfo.processInfo.environment
let buildFromSource = binaryRelease == nil || environment["PV_BUILD_FROM_SOURCE"] != nil
let buildingRelease = environment["PV_XCFRAMEWORK_BUILD"] != nil

let binaryTargets: [Target] = binaryRelease.map { release in
    release.checksums.sorted { $0.key < $1.key }.map { module, checksum in
        .binaryTarget(
            name: module,
            url: "https://github.com/Provenance-Emu/PVPatching/releases/download/\(release.version)/\(module).xcframework.zip",
            checksum: checksum
        )
    }
} ?? []

let package = Package(
    name: "PVPatching",
    platforms: [
        .iOS(.v17),
        .tvOS(.v17),
        .watchOS(.v10),
        .macOS(.v14),
        .macCatalyst(.v17),
        .visionOS(.v1)
    ],
    products: [
        .library(
            name: "PVPatching",
            type: buildingRelease && buildFromSource ? .dynamic : nil, targets: buildFromSource ? ["PVPatching"] : ["PVPatching", "PVPatchingBinarySupport"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/Provenance-Emu/PVLogging.git", .upToNextMinor(from: "1.0.1")),
        // Streaming IPS/BPS/UPS/PPF/xdelta3 engine shared with iCube and iFly. Change it in that
        // repo, tag a release, then bump the version here; there is no local copy to edit.
        .package(url: "https://github.com/Provenance-Emu/PVPatchEngine.git", exact: "1.0.5")
    ],
    targets: buildFromSource ? [
        .target(
            name: "PVPatching",
            dependencies: [
                .product(name: "PVLoggingCore", package: "PVLogging"),
                .product(name: "PVPatchEngine", package: "PVPatchEngine")
            ],
            path: "Sources/PVPatching"
        ),
    ] + (buildingRelease ? [] : [
        .testTarget(
            name: "PVPatchingTests",
            dependencies: ["PVPatching"],
            path: "Tests/PVPatchingTests",
            resources: [
                .copy("Resources")
            ]
        )
    ]) : binaryTargets + [
        .target(name: "PVPatchingBinarySupport", dependencies: [.product(name: "PVLoggingCore", package: "PVLogging"), .product(name: "PVPatchEngine", package: "PVPatchEngine")], path: "Support")
    ],
    swiftLanguageModes: [.v5, .v6],
    cLanguageStandard: .gnu18,
    cxxLanguageStandard: .gnucxx20
)
