import SwiftUI
import Observation

/// Plugin de fechas de vencimiento. Guarda la fecha de cada tarea en su propio fichero;
/// como plugin de datos, la borra cuando se borra la tarea; como plugin de vista,
/// aporta la fecha de la fila, el selector del detalle y su ajuste.
@Observable
final class DueDatePlugin: DataPlugin, ViewPlugin {
    let name = "Fechas de vencimiento"

    /// Las fechas guardadas. Cada cambio se guarda.
    private(set) var dueDates: [TaskDueDate] = [] {
        didSet { save() }
    }

    @ObservationIgnored private let config: AppConfig
    @ObservationIgnored private let storageProvider: DueDateStorageProvider
    @ObservationIgnored private var loaded = false

    /// El último guardado lanzado, para que las pruebas puedan esperarlo.
    @ObservationIgnored private(set) var lastSave: _Concurrency.Task<Void, Never>?

    /// El que usa el registro al cargar el manifiesto: guarda en due-dates.json.
    convenience init(context: PluginContext) {
        self.init(config: context.config)
    }

    /// Las pruebas eligen dónde se guarda.
    init(config: AppConfig, storageProvider: DueDateStorageProvider = JSONDueDateStorageProvider()) {
        self.config = config
        self.storageProvider = storageProvider
        _Concurrency.Task { await loadDueDates() }
    }

    /// Carga las fechas guardadas, solo la primera vez. Si no hay fichero, no hay fechas.
    func loadDueDates() async {
        guard !loaded else { return }
        loaded = true
        do {
            dueDates = try await storageProvider.loadDueDates()
        } catch {
            print("No se han cargado fechas: \(error)")
        }
    }

    /// La fecha de una tarea, si tiene.
    func dueDate(for taskID: UUID) -> Date? {
        dueDates.first { $0.taskID == taskID }?.date
    }

    /// Pone o quita (nil) la fecha de una tarea.
    func setDueDate(_ date: Date?, for taskID: UUID) {
        var updated = dueDates.filter { $0.taskID != taskID }
        if let date {
            updated.append(TaskDueDate(taskID: taskID, date: date))
        }
        dueDates = updated  // un solo cambio: se guarda una vez
    }

    // MARK: - DataPlugin: el registro nos avisa al borrar una tarea

    func willDeleteTask(_ task: Task) {
        guard dueDate(for: task.id) != nil else { return }
        setDueDate(nil, for: task.id)
        print("\(name): borrada la fecha de «\(task.title)»")
    }

    func didDeleteTask(id: UUID) {
        print("\(name): la tarea \(id) ya no existe")
    }

    // MARK: - ViewPlugin: las vistas que el plugin aporta

    /// El ajuste «Mostrar fechas de vencimiento».
    var isEnabled: Bool { config.showDueDates }

    func taskRowView(for task: Task) -> some View {
        DueDateRowView(date: dueDate(for: task.id))
    }

    func taskDetailView(for task: Task) -> some View {
        DueDateDetailView(dueDate: Binding(
            get: { self.dueDate(for: task.id) },
            set: { self.setDueDate($0, for: task.id) }
        ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar fechas de vencimiento", isOn: Binding(
            get: { self.config.showDueDates },
            set: { self.config.showDueDates = $0 }
        ))
    }

    private func save() {
        let dueDates = dueDates
        lastSave = _Concurrency.Task {
            do {
                try await storageProvider.saveDueDates(dueDates)
            } catch {
                print("No se han guardado las fechas: \(error)")
            }
        }
    }
}
