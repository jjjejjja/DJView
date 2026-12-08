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
        .target(name: "DjVuKit")
    ]
)
