// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DeciloTexto",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "DeciloTexto", targets: ["DeciloTexto"])],
    targets: [
        .target(name: "DeciloTexto"),
        .testTarget(name: "DeciloTextoTests", dependencies: ["DeciloTexto"]),
    ]
)
