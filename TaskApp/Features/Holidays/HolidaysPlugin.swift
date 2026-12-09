import SwiftUI
import Observation

/// Plugin de festivos: avisa cuando la fecha de vencimiento de una tarea cae en festivo.
/// Los festivos los pide por internet a un servicio (`HolidayService`).
///
/// No tiene datos propios de las tareas: la fecha la pone el plugin de fechas de
/// vencimiento, así que lo requiere. El núcleo no sabe que ninguno de los dos existe.
@Observable
final class HolidaysPlugin: ViewPlugin {
    /// «Festivos requiere Fechas de vencimiento»: el registro no carga un producto
    /// que lleve este plugin sin el de fechas, y crea antes el de fechas.
    static var requires: [FeaturePlugin.Type] { [DueDatePlugin.self] }

    let name = "Festivos"

    /// Los festivos ya descargados, por año. Al llegar los de un año, las vistas
    /// que los han consultado se vuelven a dibujar.
    private(set) var holidaysByYear: [Int: [Holiday]] = [:]

    /// El ajuste «Avisar de festivos». Es del plugin: lo guarda él, no `AppConfig`.
    var showHolidays: Bool {
        didSet {
            defaults.set(showHolidays, forKey: "showHolidays")
            // En Linux y Windows, UserDefaults escribe en disco más tarde: lo forzamos ya.
            defaults.synchronize()
        }
    }

    @ObservationIgnored private let dueDatePlugin: DueDatePlugin
    @ObservationIgnored private let service: HolidayService
    @ObservationIgnored private let region: String
    @ObservationIgnored private let defaults: UserDefaults
    /// Los años que ya se han pedido: cada año se pide una sola vez.
    @ObservationIgnored private var requestedYears: Set<Int> = []
    /// La última descarga lanzada, para que las pruebas puedan esperarla.
    @ObservationIgnored private(set) var lastLoad: _Concurrency.Task<Void, Never>?

    /// El que usa el registro al cargar el manifiesto. El plugin de fechas ya está
    /// creado: lo ha declarado en `requires`.
    convenience init(context: PluginContext) {
        guard let dueDatePlugin = context.plugin(DueDatePlugin.self) else {
            fatalError("Festivos requiere el plugin de fechas de vencimiento")
        }
        self.init(dueDatePlugin: dueDatePlugin)
    }

    /// Las pruebas eligen el servicio (un doble), la comunidad y dónde se guarda el ajuste.
    init(dueDatePlugin: DueDatePlugin,
         service: HolidayService = NagerHolidayService(),
         region: String = "ES-AN",
         defaults: UserDefaults = .standard) {
        self.dueDatePlugin = dueDatePlugin
        self.service = service
        self.region = region
        self.defaults = defaults
        showHolidays = defaults.object(forKey: "showHolidays") as? Bool ?? true
    }

    // MARK: - Festivos

    /// Descarga los festivos de un año. Si falla (sin red, por ejemplo), la app
    /// sigue funcionando: solo se queda sin avisos de ese año.
    func loadHolidays(year: Int) async {
        requestedYears.insert(year)
        do {
            let holidays = try await service.holidays(year: year)
            holidaysByYear[year] = holidays
            print("\(name): descargados \(holidays.count) festivos de \(year)")
        } catch {
            print("\(name): no se han podido descargar los festivos de \(year): \(error)")
        }
    }

    /// El festivo de un día en nuestra comunidad, si lo es y ya se conocen los festivos
    /// de ese año. La primera vez que se pregunta por un año, se piden en segundo plano.
    func holiday(on date: Date) -> Holiday? {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let dayOfMonth = parts.day else { return nil }
        if !requestedYears.contains(year) {
            requestedYears.insert(year)
            lastLoad = _Concurrency.Task { await loadHolidays(year: year) }
        }
        // El día con el formato de la API: "2026-12-25".
        let day = String(format: "%04d-%02d-%02d", year, month, dayOfMonth)
        return holidaysByYear[year]?.first { $0.day == day && $0.applies(in: region) }
    }

    /// El festivo en el que vence una tarea, si tiene fecha y cae en festivo.
    func holiday(for taskID: UUID) -> Holiday? {
        guard let dueDate = dueDatePlugin.dueDate(for: taskID) else { return nil }
        return holiday(on: dueDate)
    }

    // MARK: - ViewPlugin: las vistas que el plugin aporta

    /// Sin fechas a la vista no hay nada de lo que avisar.
    var isEnabled: Bool { showHolidays && dueDatePlugin.isEnabled }

    func taskRowView(for task: Task) -> some View {
        HolidayRowView(holiday: holiday(for: task.id))
    }

    func taskDetailView(for task: Task) -> some View {
        HolidayDetailView(holiday: holiday(for: task.id))
    }

    func settingsView() -> some View {
        Toggle("Avisar de festivos", isOn: Binding(
            get: { self.showHolidays },
            set: { self.showHolidays = $0 }
        ))
    }
}
