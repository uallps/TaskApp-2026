import Foundation
import Testing
@testable import TaskApp

/// Pruebas del plugin de fechas: sus datos, su ajuste y cómo responde cuando
/// el núcleo borra una tarea. Como AppConfigTests, usan sus propios ajustes.
@Suite("Plugin: DueDatePlugin", .serialized)
final class DueDatePluginTests {
    static let suiteName = "TaskAppTests.DueDatePlugin"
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

    /// Crea el plugin con un espía y espera a que cargue sus fechas.
    func makePlugin(storage: SpyDueDateStorageProvider) async -> DueDatePlugin {
        let plugin = DueDatePlugin(config: config, storageProvider: storage)
        await plugin.loadDueDates()
        return plugin
    }

    @Test("Carga las fechas guardadas")
    func loadsSavedDates() async {
        let taskID = UUID()
        let date = Date(timeIntervalSince1970: 0)
        let storage = SpyDueDateStorageProvider(datesToLoad: [TaskDueDate(taskID: taskID, date: date)])

        let plugin = await makePlugin(storage: storage)

        #expect(plugin.dueDate(for: taskID) == date)
    }

    @Test("Poner, cambiar y quitar la fecha de una tarea")
    func setChangeAndRemoveDate() async {
        let plugin = await makePlugin(storage: SpyDueDateStorageProvider())
        let taskID = UUID()
        let first = Date(timeIntervalSince1970: 0)
        let second = Date(timeIntervalSince1970: 86_400)

        plugin.setDueDate(first, for: taskID)
        #expect(plugin.dueDate(for: taskID) == first)

        plugin.setDueDate(second, for: taskID)
        #expect(plugin.dueDate(for: taskID) == second)
        #expect(plugin.dueDates.count == 1)

        plugin.setDueDate(nil, for: taskID)
        #expect(plugin.dueDate(for: taskID) == nil)
    }

    @Test("Cada cambio de fecha se guarda")
    func changesAreSaved() async {
        let storage = SpyDueDateStorageProvider()
        let plugin = await makePlugin(storage: storage)
        let taskID = UUID()

        plugin.setDueDate(Date(timeIntervalSince1970: 0), for: taskID)
        await plugin.lastSave?.value

        #expect(storage.savedLists.last?.map(\.taskID) == [taskID])
    }

    @Test("Sus vistas se muestran según el ajuste «Mostrar fechas de vencimiento»")
    func enabledFollowsSetting() async {
        let plugin = await makePlugin(storage: SpyDueDateStorageProvider())

        config.showDueDates = false
        #expect(plugin.isEnabled == false)

        config.showDueDates = true
        #expect(plugin.isEnabled)
    }

    // Prueba de integración: ViewModel + registro + plugin, juntos.
    @Test("Al borrar una tarea en la lista, el plugin borra su fecha")
    func deletingTaskDeletesItsDate() async {
        let task = Task(title: "Con fecha")
        let plugin = await makePlugin(storage: SpyDueDateStorageProvider())
        plugin.setDueDate(Date(), for: task.id)
        let registry = PluginRegistry()
        registry.register(plugin)
        let viewModel = await makeViewModel(storage: SpyStorageProvider(tasksToLoad: [task]), registry: registry)

        viewModel.removeTask(id: task.id)

        #expect(plugin.dueDate(for: task.id) == nil)
    }
}
