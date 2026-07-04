// swift-tools-version:5.7
// Minimal Swift Package Manager project wired into Buildkite Test Engine.
//
// The only Test-Engine-specific bits are:
//   1. the test-collector-swift package dependency below, and
//   2. adding the `BuildkiteTestCollector` product to the test target.
// Everything else is a normal SwiftPM library + XCTest suite.
import PackageDescription

let package = Package(
  name: "Calculator",
  dependencies: [
    // Buildkite Test Engine collector for Swift / XCTest.
    // https://github.com/buildkite/test-collector-swift
    .package(url: "https://github.com/buildkite/test-collector-swift", from: "0.3.0")
  ],
  targets: [
    // Trivial code under test.
    .target(name: "Calculator"),

    // XCTest target. Adding the BuildkiteTestCollector product here is what
    // turns on analytics collection for these tests.
    .testTarget(
      name: "CalculatorTests",
      dependencies: [
        "Calculator",
        .product(name: "BuildkiteTestCollector", package: "test-collector-swift")
      ]
    )
  ]
)
