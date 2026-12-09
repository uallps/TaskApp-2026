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

    /// Añade un plugin ya creado. Registrar dos veces el mismo no hace nada.
    func register(_ plugin: FeaturePlugin) {
        guard !plugins.contains(where: { $0 === plugin }) else { return }
        plugins.append(plugin)
        print("Plugin registrado: \(plugin.name)")
    }

    // MARK: - Carga del manifiesto

    /// Crea y registra los plugins de un producto a partir de sus tipos (el manifiesto).
    /// Antes comprueba que el producto es válido: cada plugin tiene los que requiere.
    /// Los crea en orden: primero los requeridos, luego los que dependen de ellos.
    func load(_ manifest: [FeaturePlugin.Type], config: AppConfig) throws {
        // 1. Cada plugin requerido tiene que estar en el manifiesto.
        for pluginType in manifest {
            for required in pluginType.requires where !manifest.contains(where: { $0 == required }) {
                throw PluginError.missingRequirement(plugin: "\(pluginType)", requires: "\(required)")
            }
        }

        // 2. Se crea, en cada vuelta, el primer plugin que ya tiene creados todos los que requiere.
        let context = PluginContext(config: config, registry: self)
        var pending = manifest
        while !pending.isEmpty {
            guard let index = pending.firstIndex(where: { $0.requires.allSatisfy(isLoaded) }) else {
                // Quedan plugins, pero todos esperan a otro: se requieren en círculo.
                throw PluginError.circularRequirement(plugins: pending.map { "\($0)" })
            }
            let pluginType = pending.remove(at: index)
            // Un tipo repetido en el manifiesto se crea una sola vez.
            if !isLoaded(pluginType) {
                register(pluginType.init(context: context))
            }
        }
    }

    /// Si ya hay un plugin de ese tipo.
    private func isLoaded(_ pluginType: FeaturePlugin.Type) -> Bool {
        plugins.contains { type(of: $0) == pluginType }
    }

    /// El plugin registrado de un tipo, si lo hay. Así un plugin llega a otro del que
    /// depende sin que ninguno de los dos pase por el núcleo.
    func plugin<P: FeaturePlugin>(_ type: P.Type) -> P? {
        plugins.lazy.compactMap { $0 as? P }.first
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
