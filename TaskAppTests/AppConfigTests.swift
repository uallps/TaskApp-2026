import Foundation
import Testing
@testable import TaskApp

/// Pruebas de los ajustes. Usan su propio UserDefaults («TaskAppTests.AppConfig»),
/// no el de la app: no cambian los ajustes de verdad.
/// Es una clase para poder limpiar al terminar: Swift Testing crea una instancia
/// nueva para cada prueba, así que `init` prepara y `deinit` limpia.
/// `.serialized`: todas comparten esos ajustes, así que se ejecutan de una en una.
@Suite("Ajustes: AppConfig", .serialized)
final class AppConfigTests {
    static let suiteName = "TaskAppTests.AppConfig"
    let defaults: UserDefaults

    init() {
        defaults = UserDefaults(suiteName: Self.suiteName)!
        // Empezamos siempre con los ajustes vacíos, como la primera vez que se abre la app.
        defaults.removePersistentDomain(forName: Self.suiteName)
    }

    deinit {
        defaults.removePersistentDomain(forName: Self.suiteName)
    }

    @Test("La primera vez se muestra todo y se guarda en JSON")
    func defaultValues() {
        let config = AppConfig(defaults: defaults)

        #expect(config.showDueDates)
        #expect(config.showPriorities)
        #expect(config.storageType == .json)
    }

    @Test("Los cambios se conservan al volver a abrir la app")
    func changesArePersisted() {
        let config = AppConfig(defaults: defaults)
        config.showDueDates = false
        config.showPriorities = false

        // Una configuración nueva sobre los mismos UserDefaults: como al reiniciar.
        let reopened = AppConfig(defaults: defaults)

        #expect(reopened.showDueDates == false)
        #expect(reopened.showPriorities == false)
    }

    @Test("Un almacenamiento desconocido vuelve a JSON")
    func unknownStorageFallsBackToJSON() {
        defaults.set("Papel", forKey: "storageType")

        let config = AppConfig(defaults: defaults)

        #expect(config.storageType == .json)
    }
}
