// swift-tools-version: 6.0
import PackageDescription

// How PayStream keeps its figures on the phone: one protected, versioned file. No network.
let package = Package(
    name: "BookStore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "BookStore", targets: ["BookStore"])],
    dependencies: [.package(path: "../ForecastEngine")],
    targets: [
        .target(name: "BookStore", dependencies: [.product(name: "ForecastEngine", package: "ForecastEngine")]),
        .testTarget(
            name: "BookStoreTests",
            dependencies: ["BookStore", .product(name: "ForecastSamples", package: "ForecastEngine")],
            resources: [.copy("Fixtures")]
        ),
    ]
)
