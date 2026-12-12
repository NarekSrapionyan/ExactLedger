// swift-tools-version: 6.2
import PackageDescription

// Test harness only. The shipping app keeps all layers as Xcode groups in one target.
let package = Package(
    name: "ExactLedgerAuthChecks",
    platforms: [.macOS(.v14)],
    dependencies: [.package(url: "https://github.com/Alamofire/Alamofire.git", exact: "5.12.2")],
    targets: [
        .target(
            name: "AuthTestSupport",
            dependencies: [.product(name: "Alamofire", package: "Alamofire")],
            path: "ExactLedger/ExactLedger",
            exclude: ["Views", "Assets.xcassets", "ContentView.swift", "MyApp.swift"],
            sources: ["App", "Models", "Services", "Repositories", "ViewModels"],
            resources: [.copy("Resources/Localizable.xcstrings")],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(name: "AuthTests", dependencies: ["AuthTestSupport", .product(name: "Alamofire", package: "Alamofire")],
                    path: "Tests/AuthTests")
    ],
    swiftLanguageModes: [.v5]
)
