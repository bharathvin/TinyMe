// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TinyMe",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "TinyMe", targets: ["TinyMe"])],
    targets: [
        .target(name: "RoutineCore"),
        .executableTarget(name: "TinyMe", dependencies: ["RoutineCore"], resources: [.copy("StudioResources")]),
        .testTarget(name: "RoutineCoreTests", dependencies: ["RoutineCore"]),
        .testTarget(name: "TinyMeTests", dependencies: ["TinyMe", "RoutineCore"])
    ]
)
