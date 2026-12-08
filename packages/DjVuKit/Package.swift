// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DjVuKit",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(name: "DjVuKit", targets: ["DjVuKit"])
    ],
    targets: [
        .binaryTarget(
            name: "DjVuLibre",
            path: "Vendor/DjVuLibre.xcframework"
        ),
        .target(
            name: "CDjVuLibre",
            dependencies: [
                "DjVuLibre"
            ],
            path: "Sources/CDjVuLibre",
            publicHeadersPath: "include",
            linkerSettings: [
                .linkedLibrary("c++")
            ]
        ),
        .target(
            name: "DjVuKit",
            dependencies: [
                "CDjVuLibre"
            ]
        )
    ]
)
