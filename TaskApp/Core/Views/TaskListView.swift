import SwiftUI

struct TaskListView: View {
    @State private var viewModel: TaskListViewModel
    /// La configuración la crea la app y llega por el entorno: es la misma que edita Ajustes.
    @Environment(AppConfig.self) private var config

    /// Quien crea la lista decide dónde se guardan las tareas.
    init(storageProvider: StorageProvider = JSONStorageProvider()) {
        _viewModel = State(wrappedValue: TaskListViewModel(storageProvider: storageProvider))
    }

    var body: some View {
        NavigationStack {
            List {
                // Cada fila: enlace al detalle de la tarea, con menú contextual para borrarla.
                // Va escrita aquí dentro y no en una función aparte `-> some View`: con la
                // función, la vista previa de este fichero se cerraba en Xcode 27.
                ForEach(viewModel.tasks) { task in
                    NavigationLink(destination: TaskDetailView(task: binding(for: task))) {
                        TaskRowView(
                            task: task,
                            showPriorities: config.showPriorities,
                            toggleCompletion: { viewModel.toggleCompletion(id: task.id) }
                        )
                        .contextMenu {
                            Button("Eliminar tarea") {
                                viewModel.removeTask(id: task.id)
                            }
                        }
                    }
                }
            }
            .toolbar {
                Button("Añadir tarea") {
                    viewModel.addTask()
                }
            }
            .navigationTitle("Tareas")
        }
    }

    /// Un enlace (Binding) para que el detalle edite la tarea. No toca los datos:
    /// leer y escribir se traducen a métodos del ViewModel.
    private func binding(for task: Task) -> Binding<Task> {
        Binding(
            get: { viewModel.task(id: task.id) ?? task },
            set: { viewModel.updateTask($0) }
        )
    }
}

// Vista previa: Xcode la dibuja en el lienzo (Canvas) sin que haya que ejecutar la app
// y navegar hasta ella. Usa tareas en memoria y una configuración propia: no toca tasks.json.
#Preview {
    TaskListView(storageProvider: MockStorageProvider())
        .environment(AppConfig())
}
