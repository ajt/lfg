// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "LFG",
  platforms: [.macOS(.v15)],
  targets: [
    .executableTarget(name: "LFG", path: "Sources/LFG"),
    .testTarget(name: "LFGTests", dependencies: ["LFG"], path: "Tests/LFGTests"),
  ]
)
