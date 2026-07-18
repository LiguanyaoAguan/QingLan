// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "QingLan",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "QingLan",
            path: "Sources/QingLan",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement")
            ]
        )
    ]
)
