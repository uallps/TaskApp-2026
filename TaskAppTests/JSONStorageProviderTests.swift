import Foundation
import Testing
@testable import TaskApp

/// Pruebas del almacenamiento JSON. Escriben ficheros de verdad, pero en una
/// carpeta temporal: nunca en Documentos.
@Suite("Almacenamiento: JSONStorageProvider")
struct JSONStorageProviderTests {

    @Test("Lo que se guarda se vuelve a leer igual")
    func savedTasksCanBeLoaded() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let tasks = [Task(title: "A", priority: .low), Task(title: "B", isCompleted: true)]

        try await JSONStorageProvider(directory: directory).saveTasks(tasks: tasks)
        // Otro proveedor sobre la misma carpeta: como al cerrar y abrir la app.
        let loaded = try await JSONStorageProvider(directory: directory).loadTasks()

        #expect(loaded == tasks)
    }

    @Test("Si aún no hay fichero, cargar lanza un error")
    func loadingWithoutFileThrows() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        await #expect(throws: (any Error).self) {
            try await JSONStorageProvider(directory: directory).loadTasks()
        }
    }

    @Test("Si la carpeta no existe, guardar la crea")
    func savingCreatesFolder() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let missingFolder = directory.appendingPathComponent("Documentos")

        try await JSONStorageProvider(directory: missingFolder).saveTasks(tasks: [Task(title: "A")])

        #expect(FileManager.default.fileExists(atPath: missingFolder.appendingPathComponent("tasks.json").path))
    }
}
