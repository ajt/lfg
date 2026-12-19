// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "LFG",
  platforms: [.macOS(.v15)],
  dependencies: [
    .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.6.0"),
  ],
  targets: [
    .executableTarget(
      name: "LFG",
      dependencies: [.product(name: "Sparkle", package: "Sparkle")],
      path: "Sources/LFG"
    ),
    .testTarget(name: "LFGTests", dependencies: ["LFG"], path: "Tests/LFGTests"),
  ]
)
