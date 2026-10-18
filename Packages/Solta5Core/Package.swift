// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Solta5Core",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
    ],
    products: [
        .library(name: "Solta5Core", targets: ["Solta5Core"]),
    ],
    dependencies: [
        // Apple's swift-crypto: CryptoKit-compatible API that also builds on Linux,
        // so the whole core (ECDH P-256, HKDF, HMAC, SHA, MD5) compiles and `swift test`s
        // on the macOS CI runner and on Linux dev machines alike.
        .package(url: "https://github.com/apple/swift-crypto.git", from: "3.0.0"),
    ],
    targets: [
        .target(
            name: "Solta5Core",
            dependencies: [
                .product(name: "Crypto", package: "swift-crypto"),
            ]
        ),
        .testTarget(
            name: "Solta5CoreTests",
            dependencies: ["Solta5Core"]
        ),
    ]
)
