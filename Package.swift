// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Zhijian",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "DictionaryCore", targets: ["DictionaryCore"]),
        .executable(name: "ZhijianApp", targets: ["ZhijianApp"]),
        .executable(name: "zhijian", targets: ["ZhijianCLI"]),
        .executable(name: "DictionaryChecks", targets: ["DictionaryChecks"]),
        .executable(name: "MathRenderingChecks", targets: ["MathRenderingChecks"])
    ],
    dependencies: [
        .package(path: "Vendor/LaTeXSwiftUI"),
        // Newer SwiftDraw releases require SwiftUI macros absent from standalone CLT.
        .package(url: "https://github.com/swhitty/SwiftDraw", exact: "0.27.0"),
        .package(path: "Vendor/MathJaxSwift")
    ],
    targets: [
        .systemLibrary(name: "CSQLite"),
        .target(name: "DictionaryCore", dependencies: ["CSQLite"], resources: [.process("Resources")]),
        .target(name: "ReadingText", dependencies: ["LaTeXSwiftUI"]),
        .executableTarget(name: "ZhijianApp", dependencies: ["DictionaryCore", "ReadingText"]),
        .executableTarget(name: "ZhijianCLI", dependencies: ["DictionaryCore"]),
        .executableTarget(name: "DictionaryChecks", dependencies: ["DictionaryCore"], path: "Tests/DictionaryCoreTests"),
        .executableTarget(name: "MathRenderingChecks", dependencies: ["DictionaryCore", "ReadingText", "LaTeXSwiftUI", "MathJaxSwift"], path: "Tests/MathRenderingChecks")
    ]
)
