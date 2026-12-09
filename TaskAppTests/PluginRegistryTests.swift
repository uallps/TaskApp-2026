import Foundation
import Testing
@testable import TaskApp

// Plugins de mentira para probar el registro: solo importa qué requiere cada uno.

/// No requiere a nadie.
final class BasePlugin: FeaturePlugin {
    let name = "Base"
    init(context: PluginContext) {}
}

/// Requiere `BasePlugin` y, al crearse, lo busca en el contexto.
final class ExtraPlugin: FeaturePlugin {
    static var requires: [FeaturePlugin.Type] { [BasePlugin.self] }
    let name = "Extra"
    /// El plugin requerido que encontró al crearse (nil, si aún no existía).
    let foundBase: BasePlugin?

    init(context: PluginContext) {
        foundBase = context.plugin(BasePlugin.self)
    }
}

/// Dos plugins que se requieren el uno al otro.
final class ChickenPlugin: FeaturePlugin {
    static var requires: [FeaturePlugin.Type] { [EggPlugin.self] }
    let name = "Gallina"
    init(context: PluginContext) {}
}

final class EggPlugin: FeaturePlugin {
    static var requires: [FeaturePlugin.Type] { [ChickenPlugin.self] }
    let name = "Huevo"
    init(context: PluginContext) {}
}

/// Pruebas del registro: cómo convierte un manifiesto (una lista de tipos) en los
/// plugins de un producto y cómo rechaza los productos que no son válidos.
@Suite("Registro: PluginRegistry", .serialized)
final class PluginRegistryTests {
    static let suiteName = "TaskAppTests.PluginRegistry"
    let defaults: UserDefaults
    let config: AppConfig

    init() {
        defaults = UserDefaults(suiteName: Self.suiteName)!
        defaults.removePersistentDomain(forName: Self.suiteName)
        config = AppConfig(defaults: defaults)
    }

    deinit {
        defaults.removePersistentDomain(forName: Self.suiteName)
    }

    @Test("Un manifiesto vacío es el producto base: ningún plugin")
    func emptyManifest() throws {
        let registry = PluginRegistry()

        try registry.load([], config: config)

        #expect(registry.plugins.isEmpty)
    }

    @Test("Crea un plugin por cada tipo del manifiesto")
    func createsThePlugins() throws {
        let registry = PluginRegistry()

        try registry.load([BasePlugin.self, ExtraPlugin.self], config: config)

        #expect(registry.plugins.map(\.name) == ["Base", "Extra"])
    }

    @Test("Crea antes el plugin requerido, aunque el manifiesto lo nombre después")
    func createsRequirementsFirst() throws {
        let registry = PluginRegistry()

        try registry.load([ExtraPlugin.self, BasePlugin.self], config: config)

        #expect(registry.plugins.map(\.name) == ["Base", "Extra"])
        // Al crearse, Extra ya encontró a Base en el contexto.
        let extra = try #require(registry.plugin(ExtraPlugin.self))
        #expect(extra.foundBase === registry.plugin(BasePlugin.self))
    }

    @Test("Rechaza un producto al que le falta un plugin requerido")
    func rejectsMissingRequirement() {
        let registry = PluginRegistry()

        #expect(throws: PluginError.missingRequirement(plugin: "ExtraPlugin", requires: "BasePlugin")) {
            try registry.load([ExtraPlugin.self], config: self.config)
        }
        // No se queda a medias: no ha creado ninguno.
        #expect(registry.plugins.isEmpty)
    }

    @Test("Rechaza los plugins que se requieren en círculo")
    func rejectsCircularRequirement() {
        let registry = PluginRegistry()

        #expect(throws: PluginError.circularRequirement(plugins: ["ChickenPlugin", "EggPlugin"])) {
            try registry.load([ChickenPlugin.self, EggPlugin.self], config: self.config)
        }
    }

    @Test("Un tipo repetido en el manifiesto se crea una sola vez")
    func duplicatesAreCreatedOnce() throws {
        let registry = PluginRegistry()

        try registry.load([BasePlugin.self, BasePlugin.self], config: config)

        #expect(registry.plugins.count == 1)
    }

    // La prueba que más importa en una línea de productos: se ejecuta una vez por
    // producto (swift test --traits Premium...), así que revisa el manifiesto de cada uno.
    @Test("El manifiesto de este producto es válido y lleva sus plugins")
    func productManifestIsValid() throws {
        let registry = PluginRegistry()

        try registry.load(PluginManifest.plugins, config: config)

        var expected: [String] = []
#if FechasVencimiento
        expected.append("Fechas de vencimiento")
#endif
#if Festivos
        expected.append("Festivos")
#endif
        #expect(registry.plugins.map(\.name) == expected)
    }
}
