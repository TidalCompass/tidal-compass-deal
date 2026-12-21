// swift-tools-version:5.9
// ForecastKit: the forecast data, rules and formatting shared by the app and its widgets.
// No UI here, so it also builds and tests on its own: `swift test` in this folder.
import PackageDescription

let package = Package(
    name: "ForecastKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "ForecastKit", targets: ["ForecastKit"])],
    targets: [
        .target(name: "ForecastKit"),
        .testTarget(name: "ForecastKitTests", dependencies: ["ForecastKit"], resources: [.copy("Fixtures")]),
    ]
)
