import SwiftUI

/// Fila de una tarea. No conoce el ViewModel: recibe los flags y la acción.
/// Sí conoce el plugin de fechas: le pide su vista (acoplamiento que la sesión 8 quita).
struct TaskRowView: View {
    let task: Task
    let dueDates: DueDatePlugin
    let showDueDates: Bool
    let showPriorities: Bool
    let toggleCompletion: () -> Void

    var body: some View {
        HStack {
            Button(action: toggleCompletion) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(.taskAccent)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading) {
                Text(task.title)
                    .strikethrough(task.isCompleted)
                if showDueDates {
                    DueDateRowView(plugin: dueDates, taskID: task.id)
                }
#if Prioridades
                if showPriorities, let priority = task.priority {
                    Text("Prioridad: \(priority.rawValue)")
                        .taskCaption(color: priority.color)
                }
#endif
            }
        }
    }
}
