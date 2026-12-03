import Foundation

/// Codable: la tarea se puede guardar y leer en JSON.
/// Equatable: dos tareas se pueden comparar con `==` (lo usan las pruebas).
/// La fecha de vencimiento ya no está aquí: es un dato del plugin DueDate.
struct Task: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var isCompleted: Bool = false
    var priority: Priority?
}
