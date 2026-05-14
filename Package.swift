// swift-tools-version:5.7
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "SwiftGOAPPlayground",
    platforms: [
        .iOS("16.0")
    ],
    products: [
        .iOSApplication(
            name: "SwiftGOAPPlayground",
            targets: ["AppModule"],
            bundleIdentifier: "com.ultrainfinity.SwiftGOAPPlayground",
            teamIdentifier: "",
            displayVersion: "1.0",
            bundleVersion: "1",
            accentColor: .presetColor(.indigo),
            supportedDeviceFamilies: [.pad, .phone],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeRight,
                .landscapeLeft,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/ultrainfinity/SwiftGOAP.git", from: "0.1.0")
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            dependencies: [
                .product(name: "SwiftGOAP", package: "SwiftGOAP")
            ],
            path: "Sources/SwiftGOAPPlayground"
        )
    ]
)
