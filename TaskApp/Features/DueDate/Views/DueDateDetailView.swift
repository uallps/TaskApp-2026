import SwiftUI

/// La fecha de vencimiento en el detalle: un interruptor para ponerla o quitarla
/// y, si la tiene, el selector de fecha.
struct DueDateDetailView: View {
    let plugin: DueDatePlugin
    let taskID: UUID

    var body: some View {
        Toggle("Fecha de vencimiento", isOn: Binding(
            get: { plugin.dueDate(for: taskID) != nil },
            set: { plugin.setDueDate($0 ? Date() : nil, for: taskID) }
        ))
        if let date = plugin.dueDate(for: taskID) {
            DatePicker("Vence", selection: Binding(
                get: { date },
                set: { plugin.setDueDate($0, for: taskID) }
            ))
        }
    }
}
