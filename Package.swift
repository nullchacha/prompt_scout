// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PromptScout",
    platforms: [
        .macOS(.v13)        // MenuBarExtra requires macOS 13+
    ],
    targets: [
        .executableTarget(
            name: "PromptScout",
            path: "PromptScout",    // all .swift files under this folder are included automatically
            exclude: ["Info.plist"], // not a source file
            linkerSettings: [
                .linkedLibrary("sqlite3")   // links the system libsqlite3
            ]
        )
    ]
)
