// swift-tools-version:5.9

import PackageDescription

let package = Package(
    name: "OneClickNamer",
    platforms: [
        .macOS(.v14) // 提高版本要求以支持所有功能
    ],
    dependencies: [
    ],
    targets: [
        .executableTarget(
            name: "OneClickNamer",
            path: "OneClickNamer",
            exclude: ["Assets.xcassets", "OneClickNamer.entitlements", "Preview Content"]
        )
    ]
)