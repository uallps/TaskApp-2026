import Foundation
@testable import TaskApp

// Dobles de prueba: objetos que ocupan el lugar de una dependencia de verdad
// (el disco, un plugin...) para que la prueba controle lo que pasa y lo revise.

/// Un fallo inventado, para probar qué hace el código cuando algo va mal.
struct SimulatedError: Error {}

/// Espía de almacenamiento: devuelve las tareas que le digamos, apunta cada
/// guardado y, si se le pide, falla al cargar.
final class SpyStorageProvider: StorageProvider {
    var tasksToLoad: [Task]
    var failsOnLoad = false
    /// Cada lista que le han mandado guardar, en orden.
    private(set) var savedLists: [[Task]] = []

    init(tasksToLoad: [Task] = []) {
        self.tasksToLoad = tasksToLoad
    }

    func loadTasks() async throws -> [Task] {
        if failsOnLoad { throw SimulatedError() }
        return tasksToLoad
    }

    func saveTasks(tasks: [Task]) async throws {
        savedLists.append(tasks)
    }
}

/// Lo mismo para las fechas del plugin DueDate.
final class SpyDueDateStorageProvider: DueDateStorageProvider {
    var datesToLoad: [TaskDueDate]
    private(set) var savedLists: [[TaskDueDate]] = []

    init(datesToLoad: [TaskDueDate] = []) {
        self.datesToLoad = datesToLoad
    }

    func loadDueDates() async throws -> [TaskDueDate] {
        datesToLoad
    }

    func saveDueDates(_ dueDates: [TaskDueDate]) async throws {
        savedLists.append(dueDates)
    }
}

/// Espía de plugin de datos: apunta los avisos del registro, en orden.
final class SpyDataPlugin: DataPlugin {
    let name = "Espía"
    private(set) var events: [String] = []

    init() {}
    /// Lo pide el protocolo: así lo crearía el registro desde un manifiesto.
    init(context: PluginContext) {}

    func willDeleteTask(_ task: Task) {
        events.append("antes de borrar «\(task.title)»")
    }

    func didDeleteTask(id: UUID) {
        events.append("después de borrar")
    }
}

/// Doble del servicio de festivos: no sale a internet. Devuelve los festivos que le
/// digamos, apunta los años que le piden y, si se le pide, falla como si no hubiera red.
final class StubHolidayService: HolidayService {
    var holidaysToReturn: [Holiday]
    var fails = false
    /// Cada año que le han pedido, en orden.
    private(set) var requestedYears: [Int] = []

    init(holidaysToReturn: [Holiday] = []) {
        self.holidaysToReturn = holidaysToReturn
    }

    func holidays(year: Int) async throws -> [Holiday] {
        requestedYears.append(year)
        if fails { throw SimulatedError() }
        return holidaysToReturn
    }
}

/// Un día concreto a mediodía, en el calendario y la zona horaria del equipo.
func makeDate(year: Int, month: Int, day: Int) -> Date {
    Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
}

/// Una carpeta temporal nueva y vacía. Cada prueba usa la suya.
func makeTemporaryDirectory() throws -> URL {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("TaskAppTests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory
}
