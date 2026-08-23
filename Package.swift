// swift-tools-version: 5.9

import Foundation
import PackageDescription

let packageDirectory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let extensionDirectory = packageDirectory.appendingPathComponent("Vendor/Python3.14/Extensions")

var pythonExtensionTargets: [Target] = []
var pythonSupportDependencies: [Target.Dependency] = ["CPythonSupport"]

if let frameworks = try? FileManager.default.contentsOfDirectory(
  at: extensionDirectory,
  includingPropertiesForKeys: nil
) {
  for framework
    in frameworks
    .filter({ $0.pathExtension == "xcframework" })
    .sorted(by: { $0.lastPathComponent < $1.lastPathComponent })
  {
    let name = framework.deletingPathExtension().lastPathComponent
    pythonExtensionTargets.append(
      .binaryTarget(
        name: name,
        path: "Vendor/Python3.14/Extensions/\(name).xcframework"
      )
    )
    pythonSupportDependencies.append(.target(name: name, condition: .when(platforms: [.iOS])))
  }
}

let package = Package(
  name: "YoutubeDL-iOS",
  platforms: [.iOS(.v13)],
  products: [
    .library(name: "YoutubeDL", targets: ["YoutubeDL"])
  ],
  dependencies: [
    .package(url: "https://github.com/pvieito/PythonKit.git", exact: "0.5.1")
  ],
  targets: [
    .binaryTarget(
      name: "Python",
      path: "Vendor/Python3.14/Python.xcframework"
    ),
    .target(
      name: "CPythonSupport",
      dependencies: ["Python"],
      publicHeadersPath: "include"
    ),
    .target(
      name: "PythonSupport",
      dependencies: pythonSupportDependencies,
      resources: [
        .copy("Resources/certificates"),
        .copy("Resources/python-stdlib")
      ]
    ),
    .target(
      name: "YoutubeDL",
      dependencies: ["PythonSupport", "PythonKit"],
      resources: [
        .copy("Resources/bootstrap")
      ]
    ),
    .testTarget(
      name: "YoutubeDL_iOSTests",
      dependencies: ["YoutubeDL", "PythonSupport", "PythonKit"]
    ),
  ] + pythonExtensionTargets
)
