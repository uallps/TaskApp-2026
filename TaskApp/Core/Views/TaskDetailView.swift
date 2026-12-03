import SwiftUI

/// Detalle de una tarea. Recibe un enlace (@Binding) a la tarea de la lista:
/// lo que se edita aquí cambia la tarea del ViewModel, sin copias.
/// Debajo, lo que añadan los plugins para esta tarea.
struct TaskDetailView: View {
    @Binding var task: Task

    var body: some View {
        Form {
            TextField("Título de la tarea", text: $task.title)
            Toggle("Completada", isOn: $task.isCompleted)
            ForEach(PluginRegistry.shared.taskDetailViews(for: task)) { pluginView in
                pluginView.view
            }
        }
        .navigationTitle(task.title)
    }
}

// `.constant` crea un Binding fijo: el detalle se ve, pero lo que se escribe no se guarda.
#Preview {
    NavigationStack {
        TaskDetailView(task: .constant(Task(title: "Preparar la sesión de pruebas")))
    }
    .padding()
}
