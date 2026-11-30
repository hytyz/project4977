// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "DoseWiseCore",
  platforms: [
    .iOS(.v26),
    .macOS(.v26),
  ],
  products: [
    .library(name: "DoseWiseCore", targets: ["DoseWiseCore"])
  ],
  targets: [
    .target(name: "DoseWiseCore"),
    .testTarget(name: "DoseWiseCoreTests", dependencies: ["DoseWiseCore"]),
  ]
)
