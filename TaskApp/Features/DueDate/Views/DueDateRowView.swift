import SwiftUI

/// La fecha de vencimiento en la fila de una tarea (nada, si no tiene).
struct DueDateRowView: View {
    let plugin: DueDatePlugin
    let taskID: UUID

    var body: some View {
        if let date = plugin.dueDate(for: taskID) {
            Text("Vence: \(date.formatted(date: .abbreviated, time: .shortened))")
                .taskCaption()
        }
    }
}
