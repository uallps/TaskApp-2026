import Foundation
import Testing
@testable import TaskApp

/// Crea el ViewModel con un espía y un registro vacío, y espera a que cargue.
/// Así la carga no llega a mitad de la prueba.
func makeViewModel(storage: SpyStorageProvider, registry: PluginRegistry) async -> TaskListViewModel {
    let viewModel = TaskListViewModel(storageProvider: storage, registry: registry)
    await viewModel.loadTasks()
    return viewModel
}

/// Pruebas del ViewModel. No hay vistas ni disco: se le pasa un espía
/// en lugar del almacenamiento de verdad.
@Suite("ViewModel: TaskListViewModel")
struct TaskListViewModelTests {

    // MARK: - Cargar

    @Test("Al cargar, las tareas guardadas sustituyen a las de ejemplo")
    func loadReplacesExamples() async {
        let saved = [Task(title: "A"), Task(title: "B", priority: .high)]

        let viewModel = await makeViewModel(storage: SpyStorageProvider(tasksToLoad: saved), registry: PluginRegistry())

        #expect(viewModel.tasks == saved)
    }

    @Test("Si falla la carga, se quedan las tareas de ejemplo")
    func failedLoadKeepsExamples() async {
        let storage = SpyStorageProvider()
        storage.failsOnLoad = true

        let viewModel = await makeViewModel(storage: storage, registry: PluginRegistry())

        #expect(viewModel.tasks.map(\.title) == ["Preparar clase", "Revisar prácticas", "Publicar materiales"])
    }

    @Test("Solo carga la primera vez")
    func loadsOnlyOnce() async {
        let storage = SpyStorageProvider(tasksToLoad: [Task(title: "Primera carga")])
        let viewModel = await makeViewModel(storage: storage, registry: PluginRegistry())

        storage.tasksToLoad = [Task(title: "Segunda carga")]
        await viewModel.loadTasks()

        #expect(viewModel.tasks.map(\.title) == ["Primera carga"])
    }

    // MARK: - Cambiar la lista

    @Test("Añadir pone una tarea nueva al final")
    func addAppendsTask() async {
        let viewModel = await makeViewModel(storage: SpyStorageProvider(), registry: PluginRegistry())

        viewModel.addTask()

        #expect(viewModel.tasks.count == 1)
        #expect(viewModel.tasks.last?.title == "Tarea de ejemplo")
    }

    @Test("Marcar varias veces alterna entre completada y pendiente", arguments: [1, 2, 3])
    func toggleAlternates(times: Int) async {
        let task = Task(title: "Alternar")
        let viewModel = await makeViewModel(storage: SpyStorageProvider(tasksToLoad: [task]), registry: PluginRegistry())

        for _ in 0..<times {
            viewModel.toggleCompletion(id: task.id)
        }

        // Un número impar de veces la deja completada.
        #expect(viewModel.task(id: task.id)?.isCompleted == (times % 2 == 1))
    }

    @Test("Editar una tarea cambia esa y no las demás")
    func updateChangesOnlyThatTask() async {
        let first = Task(title: "Primera")
        let second = Task(title: "Segunda")
        let viewModel = await makeViewModel(storage: SpyStorageProvider(tasksToLoad: [first, second]), registry: PluginRegistry())

        var edited = first
        edited.title = "Primera editada"
        viewModel.updateTask(edited)

        #expect(viewModel.tasks == [edited, second])
    }

    @Test("Borrar quita la tarea de la lista")
    func removeDeletesTask() async {
        let first = Task(title: "Se queda")
        let second = Task(title: "Se borra")
        let viewModel = await makeViewModel(storage: SpyStorageProvider(tasksToLoad: [first, second]), registry: PluginRegistry())

        viewModel.removeTask(id: second.id)

        #expect(viewModel.tasks == [first])
        #expect(viewModel.task(id: second.id) == nil)
    }

    @Test("Con un id que no existe, nada cambia")
    func unknownIDChangesNothing() async {
        let tasks = [Task(title: "Única")]
        let viewModel = await makeViewModel(storage: SpyStorageProvider(tasksToLoad: tasks), registry: PluginRegistry())
        let unknown = UUID()

        viewModel.toggleCompletion(id: unknown)
        viewModel.updateTask(Task(id: unknown, title: "No está"))
        viewModel.removeTask(id: unknown)

        #expect(viewModel.tasks == tasks)
    }

    // MARK: - Guardar

    @Test("Cada cambio se guarda")
    func changesAreSaved() async {
        let storage = SpyStorageProvider()
        let viewModel = await makeViewModel(storage: storage, registry: PluginRegistry())

        viewModel.addTask()
        // El guardado es asíncrono: esperamos a que termine antes de mirar el espía.
        await viewModel.lastSave?.value

        #expect(storage.savedLists.last == viewModel.tasks)
    }

    // MARK: - Avisos a los plugins (observador)

    @Test("Al borrar, avisa a los plugins de datos antes y después")
    func removeNotifiesPlugins() async {
        let task = Task(title: "Con aviso")
        let registry = PluginRegistry()
        let plugin = SpyDataPlugin()
        registry.register(plugin)
        let viewModel = await makeViewModel(storage: SpyStorageProvider(tasksToLoad: [task]), registry: registry)

        viewModel.removeTask(id: task.id)

        #expect(plugin.events == ["antes de borrar «Con aviso»", "después de borrar"])
    }
}
