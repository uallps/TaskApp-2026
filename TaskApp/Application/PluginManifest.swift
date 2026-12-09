import Foundation

/// El manifiesto del producto: los plugins que lleva, uno por característica elegida.
/// Es el único sitio del código que nombra los plugins. Aquí solo hay tipos: los
/// crea el registro, en el orden que piden sus dependencias.
///
/// Añadir una característica a la línea es añadir aquí un bloque `#if`.
enum PluginManifest {
    static var plugins: [FeaturePlugin.Type] {
        var plugins: [FeaturePlugin.Type] = []
#if FechasVencimiento
        plugins.append(DueDatePlugin.self)
#endif
#if Festivos
        plugins.append(HolidaysPlugin.self)
#endif
        return plugins
    }
}

// La restricción del modelo de características, comprobada al compilar:
// un producto con Festivos y sin FechasVencimiento no llega a existir.
#if Festivos && !FechasVencimiento
#error("Producto no válido: la característica Festivos requiere FechasVencimiento")
#endif
