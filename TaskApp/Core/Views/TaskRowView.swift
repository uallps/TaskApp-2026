import SwiftUI

/// Fila de una tarea. No conoce el ViewModel ni los plugins: muestra lo que
/// le dé el registro para esta tarea.
struct TaskRowView: View {
    let task: Task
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
                ForEach(PluginRegistry.shared.taskRowViews(for: task)) { pluginView in
                    pluginView.view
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
