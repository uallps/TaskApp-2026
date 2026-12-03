import SwiftUI

/// Registro de plugins. El núcleo habla con el registro, nunca con un plugin concreto.
final class PluginRegistry {
    /// El registro que usa la app (patrón Singleton).
    static let shared = PluginRegistry()

    /// Los plugins registrados, en el orden en que se registraron.
    private(set) var plugins: [FeaturePlugin] = []

    /// No es privado: cada prueba crea su propio registro vacío y no comparte
    /// los plugins con las demás pruebas ni con la app.
    init() {}

    /// Añade un plugin. Registrar dos veces el mismo no hace nada.
    func register(_ plugin: FeaturePlugin) {
        guard !plugins.contains(where: { $0 === plugin }) else { return }
        plugins.append(plugin)
        print("Plugin registrado: \(plugin.name)")
    }

    /// Los plugins que quieren saber cuándo se borra una tarea.
    private var dataPlugins: [DataPlugin] {
        plugins.compactMap { $0 as? DataPlugin }
    }

    /// Avisa a los plugins de datos de que una tarea se va a borrar.
    func notifyTaskWillBeDeleted(_ task: Task) {
        for plugin in dataPlugins {
            plugin.willDeleteTask(task)
        }
    }

    /// Avisa a los plugins de datos de que una tarea se ha borrado.
    func notifyTaskDidDelete(id: UUID) {
        for plugin in dataPlugins {
            plugin.didDeleteTask(id: id)
        }
    }

    // MARK: - Vistas de los plugins

    /// Los plugins que aportan vistas.
    private var viewPlugins: [any ViewPlugin] {
        plugins.compactMap { $0 as? any ViewPlugin }
    }

    /// Lo que añaden a la fila de una tarea los plugins activos, en orden de registro.
    func taskRowViews(for task: Task) -> [PluginView] {
        viewPlugins.filter(\.isEnabled).map { plugin in
            PluginView(id: plugin.name, view: AnyView(plugin.taskRowView(for: task)))
        }
    }

    /// Lo que añaden al detalle de una tarea los plugins activos.
    func taskDetailViews(for task: Task) -> [PluginView] {
        viewPlugins.filter(\.isEnabled).map { plugin in
            PluginView(id: plugin.name, view: AnyView(plugin.taskDetailView(for: task)))
        }
    }

    /// Los ajustes de todos los plugins, también de los apagados: así se pueden volver a encender.
    func settingsViews() -> [PluginView] {
        viewPlugins.map { plugin in
            PluginView(id: plugin.name, view: AnyView(plugin.settingsView()))
        }
    }
}

/// Una vista aportada por un plugin, lista para un `ForEach`.
struct PluginView: Identifiable {
    /// El nombre del plugin: no hay dos iguales.
    let id: String
    /// Vistas de tipos distintos guardadas con un tipo común (borrado de tipo).
    let view: AnyView
}
