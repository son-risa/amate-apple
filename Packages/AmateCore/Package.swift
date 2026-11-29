// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "AmateCore",
  platforms: [.iOS(.v18), .macOS(.v15)],
  products: [.library(name: "AmateCore", targets: ["AmateCore"])],
  targets: [
    .target(name: "AmateCore"),
    .testTarget(name: "AmateCoreTests", dependencies: ["AmateCore"]),
  ]
)
