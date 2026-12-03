import Foundation
import Testing
@testable import TaskApp

/// Pruebas del modelo: lo más sencillo de probar, porque no depende de nada.
@Suite("Modelo: Task y Priority")
struct TaskTests {

    @Test("Una tarea nueva está pendiente y sin prioridad")
    func newTaskDefaults() {
        let task = Task(title: "Preparar clase")

        #expect(task.title == "Preparar clase")
        #expect(task.isCompleted == false)
        #expect(task.priority == nil)
    }

    @Test("Cada tarea nueva tiene un id distinto")
    func newTasksHaveDifferentIDs() {
        let first = Task(title: "Igual")
        let second = Task(title: "Igual")

        #expect(first.id != second.id)
    }

    @Test("Una tarea se guarda en JSON y se lee igual")
    func taskSurvivesJSON() throws {
        let original = Task(title: "Corregir prácticas", isCompleted: true, priority: .high)

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Task.self, from: data)

        #expect(decoded == original)
    }

    @Test("Una tarea sin prioridad también se guarda y se lee")
    func taskWithoutPrioritySurvivesJSON() throws {
        let original = Task(title: "Sin prioridad")

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Task.self, from: data)

        #expect(decoded.priority == nil)
        #expect(decoded == original)
    }

    // Prueba con argumentos: se ejecuta una vez por cada pareja y cada una sale aparte.
    @Test("El texto de cada prioridad", arguments: zip(
        [Priority.low, .medium, .high],
        ["Baja", "Media", "Alta"]
    ))
    func priorityText(priority: Priority, text: String) {
        #expect(priority.rawValue == text)
    }
}
