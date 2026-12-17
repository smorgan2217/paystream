// swift-tools-version: 6.0
import PackageDescription

// The three themes, as plain numbers, so their contrast can be tested without a screen.
let package = Package(
    name: "Palette",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "Palette", targets: ["Palette"])],
    targets: [.target(name: "Palette"), .testTarget(name: "PaletteTests", dependencies: ["Palette"])]
)
