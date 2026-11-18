import SwiftUI

struct TaskListView: View {
    @State private var viewModel: TaskListViewModel
    /// La configuración la crea la app y llega por el entorno: es la misma que edita Ajustes.
    @Environment(AppConfig.self) private var config
    /// El plugin de fechas también llega por el entorno; la lista se lo pasa a la fila y al detalle.
    @Environment(DueDatePlugin.self) private var dueDates

    /// Quien crea la lista decide dónde se guardan las tareas.
    init(storageProvider: StorageProvider = JSONStorageProvider()) {
        _viewModel = State(wrappedValue: TaskListViewModel(storageProvider: storageProvider))
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.tasks) { task in
                    taskRow(task: task)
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

    /// Una fila: enlace al detalle de la tarea, con menú contextual para borrarla.
    private func taskRow(task: Task) -> some View {
        NavigationLink(destination: TaskDetailView(task: binding(for: task), dueDates: dueDates)) {
            TaskRowView(
                task: task,
                dueDates: dueDates,
                showDueDates: config.showDueDates,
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

    /// Un enlace (Binding) para que el detalle edite la tarea. No toca los datos:
    /// leer y escribir se traducen a métodos del ViewModel.
    private func binding(for task: Task) -> Binding<Task> {
        Binding(
            get: { viewModel.task(id: task.id) ?? task },
            set: { viewModel.updateTask($0) }
        )
    }
}
