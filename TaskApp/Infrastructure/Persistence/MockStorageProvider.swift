/// Almacenamiento en memoria para las vistas previas (#Preview): no lee ni escribe
/// nada en disco, así que la vista previa no toca las tareas de verdad.
final class MockStorageProvider: StorageProvider {
    private var storedTasks: [Task]

    /// Por defecto, unas tareas de ejemplo con todos los casos: pendiente, completada,
    /// con prioridad y sin ella.
    init(tasks: [Task] = MockStorageProvider.exampleTasks) {
        storedTasks = tasks
    }

    static let exampleTasks = [
        Task(title: "Preparar la sesión de pruebas", priority: .high),
        Task(title: "Corregir prácticas", isCompleted: true, priority: .medium),
        Task(title: "Publicar materiales")
    ]

    func loadTasks() async throws -> [Task] {
        storedTasks
    }

    func saveTasks(tasks: [Task]) async throws {
        storedTasks = tasks
    }
}
