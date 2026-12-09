import Foundation
import Testing
@testable import TaskApp

/// Pruebas del plugin de festivos. Ninguna sale a internet: el plugin recibe un
/// doble del servicio (`StubHolidayService`) con los festivos que interesan a cada prueba.
@Suite("Plugin: HolidaysPlugin", .serialized)
final class HolidaysPluginTests {
    static let suiteName = "TaskAppTests.HolidaysPlugin"
    let defaults: UserDefaults
    let config: AppConfig
    let dueDatePlugin: DueDatePlugin

    let christmas = Holiday(day: "2026-12-25", name: "Navidad", isNational: true, regions: nil)
    let andalusiaDay = Holiday(day: "2026-02-28", name: "Día de Andalucía", isNational: false, regions: ["ES-AN"])
    let madridDay = Holiday(day: "2026-05-02", name: "Fiesta de la Comunidad de Madrid", isNational: false, regions: ["ES-MD"])

    init() {
        defaults = UserDefaults(suiteName: Self.suiteName)!
        defaults.removePersistentDomain(forName: Self.suiteName)
        config = AppConfig(defaults: defaults)
        dueDatePlugin = DueDatePlugin(config: config, storageProvider: SpyDueDateStorageProvider())
    }

    deinit {
        defaults.removePersistentDomain(forName: Self.suiteName)
    }

    /// Crea el plugin con el doble del servicio y los festivos de 2026 ya cargados.
    func makePlugin(service: StubHolidayService) async -> HolidaysPlugin {
        let plugin = HolidaysPlugin(dueDatePlugin: dueDatePlugin, service: service,
                                    region: "ES-AN", defaults: defaults)
        await plugin.loadHolidays(year: 2026)
        return plugin
    }

    // MARK: - Codable

    @Test("El JSON de la API se convierte en festivos")
    func decodesTheAPIResponse() throws {
        // Un trozo de la respuesta real de https://date.nager.at/api/v3/PublicHolidays/2026/ES
        let json = """
        [
          {"date": "2026-02-28", "localName": "Día de Andalucía", "name": "Andalusia Day",
           "countryCode": "ES", "fixed": false, "global": false, "counties": ["ES-AN"],
           "launchYear": null, "types": ["Public"]},
          {"date": "2026-12-25", "localName": "Navidad", "name": "Christmas Day",
           "countryCode": "ES", "fixed": false, "global": true, "counties": null,
           "launchYear": null, "types": ["Public"]}
        ]
        """

        let holidays = try JSONDecoder().decode([Holiday].self, from: Data(json.utf8))

        #expect(holidays == [andalusiaDay, christmas])
    }

    // MARK: - Avisos

    @Test("Avisa si la tarea vence en un festivo nacional")
    func warnsOnNationalHoliday() async {
        let plugin = await makePlugin(service: StubHolidayService(holidaysToReturn: [christmas]))
        let taskID = UUID()

        dueDatePlugin.setDueDate(makeDate(year: 2026, month: 12, day: 25), for: taskID)

        #expect(plugin.holiday(for: taskID) == christmas)
    }

    @Test("No avisa si la tarea vence un día normal o no tiene fecha")
    func noWarningOnWorkingDay() async {
        let plugin = await makePlugin(service: StubHolidayService(holidaysToReturn: [christmas]))
        let taskID = UUID()

        #expect(plugin.holiday(for: taskID) == nil)

        dueDatePlugin.setDueDate(makeDate(year: 2026, month: 12, day: 23), for: taskID)
        #expect(plugin.holiday(for: taskID) == nil)
    }

    @Test("Avisa de los festivos de su comunidad y no de los de otra")
    func onlyHolidaysOfItsRegion() async {
        let plugin = await makePlugin(service: StubHolidayService(holidaysToReturn: [andalusiaDay, madridDay]))

        #expect(plugin.holiday(on: makeDate(year: 2026, month: 2, day: 28)) == andalusiaDay)
        #expect(plugin.holiday(on: makeDate(year: 2026, month: 5, day: 2)) == nil)
    }

    // MARK: - El servicio

    @Test("Pide los festivos de un año la primera vez que hacen falta, y solo una vez")
    func requestsEachYearOnce() async {
        let service = StubHolidayService(holidaysToReturn: [christmas])
        let plugin = HolidaysPlugin(dueDatePlugin: dueDatePlugin, service: service, defaults: defaults)
        let day = makeDate(year: 2026, month: 12, day: 25)

        // La primera vez aún no los tiene: los pide en segundo plano.
        #expect(plugin.holiday(on: day) == nil)
        await plugin.lastLoad?.value

        #expect(plugin.holiday(on: day) == christmas)
        #expect(service.requestedYears == [2026])
    }

    @Test("Sin red no hay avisos, pero el plugin sigue funcionando")
    func keepsWorkingWithoutNetwork() async {
        let service = StubHolidayService(holidaysToReturn: [christmas])
        service.fails = true

        let plugin = await makePlugin(service: service)

        #expect(plugin.holiday(on: makeDate(year: 2026, month: 12, day: 25)) == nil)
        #expect(plugin.holidaysByYear.isEmpty)
    }

    // MARK: - Ajustes y dependencias

    @Test("Su ajuste «Avisar de festivos» se conserva al volver a abrir la app")
    func settingIsPersisted() async {
        let plugin = await makePlugin(service: StubHolidayService())
        #expect(plugin.showHolidays)

        plugin.showHolidays = false

        // Un plugin nuevo sobre los mismos UserDefaults: como al reiniciar.
        let reopened = await makePlugin(service: StubHolidayService())
        #expect(reopened.showHolidays == false)
    }

    @Test("Sus vistas se muestran solo si también se muestran las fechas")
    func enabledNeedsDueDates() async {
        let plugin = await makePlugin(service: StubHolidayService())
        #expect(plugin.isEnabled)

        config.showDueDates = false
        #expect(plugin.isEnabled == false)

        config.showDueDates = true
        plugin.showHolidays = false
        #expect(plugin.isEnabled == false)
    }

    // Prueba de integración: el registro y la restricción «Festivos requiere Fechas».
    @Test("El registro no carga Festivos sin el plugin de fechas")
    func requiresDueDatePlugin() throws {
        #expect(throws: PluginError.missingRequirement(plugin: "HolidaysPlugin", requires: "DueDatePlugin")) {
            try PluginRegistry().load([HolidaysPlugin.self], config: self.config)
        }

        // Con los dos, crea primero el de fechas y Festivos lo encuentra.
        let registry = PluginRegistry()
        try registry.load([HolidaysPlugin.self, DueDatePlugin.self], config: config)
        #expect(registry.plugins.map(\.name) == ["Fechas de vencimiento", "Festivos"])
    }
}
