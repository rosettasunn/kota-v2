// Copyright (c) 2026 qunqin24 / rosettasunn. Licensed under the Apache License, Version 2.0.
// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Kota",
    // Required for the localized resources in Sources/Kota/Resources/*.lproj.
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Kota", targets: ["Kota"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "Kota",
            dependencies: [
                "CZstd"
            ],
            path: "Sources/Kota",
            resources: [
                .process("Resources")
            ],
            linkerSettings: [
                .unsafeFlags(["-Xlinker", "-platform_version",
                              "-Xlinker", "macos",
                              "-Xlinker", "14.0",
                              "-Xlinker", "26.0"])
            ]
        ),
        // zstd 1.5.7 decoder-only single-file build for Codex archived rollouts.
        .target(
            name: "CZstd",
            path: "Sources/CZstd",
            exclude: ["README.md", "LICENSE"],
            sources: ["zstddeclib.c"],
            publicHeadersPath: "include"
        )
    ]
)
