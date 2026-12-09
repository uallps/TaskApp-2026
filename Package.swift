// swift-tools-version: 6.2
// Paquete para Linux y Windows. Compila la MISMA carpeta TaskApp/ que usa Xcode
// (en Mac se abre TaskApp.xcodeproj y se usa el SwiftUI de Apple).
import PackageDescription

#if os(Linux)
let backend: Target.Dependency = .product(name: "BackendGTK4", package: "SwiftOpenUI")
#elseif os(Windows)
let backend: Target.Dependency = .product(name: "BackendWin32", package: "SwiftOpenUI")
#else
let backend: Target.Dependency? = nil
#endif

/// Los ajustes de Swift de la app y de sus pruebas.
let swiftSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v5),
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
]

let package = Package(
    name: "TaskApp",
    // Características y productos de la línea: cada trait activo es una variable de
    // compilación (#if Prioridades). En Xcode, el mismo papel lo cumple un target por producto.
    traits: [
        .trait(name: "Prioridades", description: "Característica opcional: prioridad de la tarea"),
        .trait(name: "FechasVencimiento", description: "Característica opcional: plugin de fechas de vencimiento"),
        // «Festivos requiere FechasVencimiento»: al activar Festivos se activa también la otra.
        .trait(name: "Festivos", description: "Característica opcional: plugin que avisa de los festivos",
               enabledTraits: ["FechasVencimiento"]),
        // Un producto es una selección de características.
        .trait(name: "Premium", description: "Producto Premium: prioridades, fechas de vencimiento y festivos",
               enabledTraits: ["Prioridades", "FechasVencimiento", "Festivos"]),
    ],
    dependencies: [
        .package(url: "https://github.com/uallps/SwiftOpenUI.git", branch: "uallps"),
    ],
    targets: [
        // Sustituye al SwiftUI de Apple: `import SwiftUI` trae SwiftOpenUI y su backend.
        .target(
            name: "SwiftUI",
            dependencies: [.product(name: "SwiftOpenUI", package: "SwiftOpenUI")] + [backend].compactMap { $0 },
            path: "Compat/SwiftUI"
        ),
        // Mismos ajustes de Swift que el proyecto de Xcode.
        .executableTarget(
            name: "TaskApp",
            dependencies: ["SwiftUI"],
            path: "TaskApp",
            exclude: ["Assets.xcassets"],
            swiftSettings: swiftSettings
        ),
        // Las pruebas: `swift test` (o `swift test --traits Premium` para un producto).
        .testTarget(
            name: "TaskAppTests",
            dependencies: ["TaskApp", "SwiftUI"],
            path: "TaskAppTests",
            swiftSettings: swiftSettings
        ),
    ]
)
