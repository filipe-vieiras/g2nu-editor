// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "G2NuEditor",
    platforms: [.macOS(.v14)],
    targets: [
        // Protocolo, formato de patch e catálogo de efeitos (sem UI).
        .target(name: "G2NuKit"),
        // App SwiftUI.
        .executableTarget(name: "G2NuEditor", dependencies: ["G2NuKit"]),
        // Autoteste do protocolo com dados reais: `swift run G2NuSelfTest`.
        .executableTarget(name: "G2NuSelfTest", dependencies: ["G2NuKit"]),
    ]
)
