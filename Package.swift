// swift-tools-version:5.9
import PackageDescription

// Flutter engine must match the Flutter SDK used to build
// FinikIosSdk/Frameworks/App.xcframework (updated by scripts/release.sh).
// Flutter 3.50.0 — `flutter --version --machine` -> engineRevision
let flutterEngineRevision = "371f77202a73e8dff57a8b3bff75bca55c090aee"
let flutterChecksum = "22d4b68f7d87bbb570f0297e2c81a681df765b30e07ba908a5c8c77c2aee5e7e"

let frameworks = "FinikIosSdk/Frameworks"

// Flutter app + plugin frameworks produced by `flutter build ios-framework`.
let flutterModuleFrameworks = [
    "App",
    "FlutterPluginRegistrant",
    "connectivity_plus",
    "device_info_plus",
    "objective_c",
    "share_plus",
    "sqflite_darwin",
    "url_launcher_ios",
    "webview_flutter_wkwebview",
]

let package = Package(
    name: "FinikIosSdk",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "FinikIosSdk", targets: ["FinikIosSdk"]),
    ],
    targets: [
        .target(
            name: "FinikIosSdk",
            dependencies: ["Flutter"] + flutterModuleFrameworks.map { .target(name: $0) },
            path: "FinikIosSdk/Classes"
        ),
        // Official release engine from Google's storage (same archive Flutter's own
        // Flutter.podspec uses); Flutter.xcframework sits at the archive root.
        .binaryTarget(
            name: "Flutter",
            url: "https://storage.googleapis.com/flutter_infra_release/flutter/\(flutterEngineRevision)/ios-release/artifacts.zip",
            checksum: flutterChecksum
        ),
    ] + flutterModuleFrameworks.map {
        .binaryTarget(name: $0, path: "\(frameworks)/\($0).xcframework")
    }
)
