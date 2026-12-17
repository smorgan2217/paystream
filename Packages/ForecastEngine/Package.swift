// swift-tools-version: 6.0
import PackageDescription

// The money math. No screens, storage, networking or Foundation in here (scripts/check-rules.sh).
let package = Package(
    name: "ForecastEngine",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "ForecastEngine", targets: ["ForecastEngine"]),
        .library(name: "ForecastSamples", targets: ["ForecastSamples"]),
    ],
    targets: [
        .target(name: "ForecastEngine"),
        // Made-up accounts for the trial, previews and tests. Never real figures.
        .target(name: "ForecastSamples", dependencies: ["ForecastEngine"]),
        .testTarget(name: "ForecastEngineTests", dependencies: ["ForecastEngine", "ForecastSamples"]),
    ]
)
