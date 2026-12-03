import SwiftUI

/// Pantalla de Ajustes: activa o desactiva las características en ejecución.
struct SettingsView: View {
    @Environment(AppConfig.self) private var config

    var body: some View {
        @Bindable var config = config
        // Los ajustes de los plugins (por ejemplo, «Mostrar fechas de vencimiento»).
        let pluginSettings = PluginRegistry.shared.settingsViews()
        Form {
            Section(header: Text("Características")) {
                ForEach(pluginSettings) { pluginView in
                    pluginView.view
                }
#if Prioridades
                Toggle("Mostrar prioridades", isOn: $config.showPriorities)
#else
                // Un producto sin características opcionales (el producto base).
                if pluginSettings.isEmpty {
                    Text("Este producto no tiene características opcionales.")
                        .taskCaption()
                }
#endif
            }
#if canImport(SwiftData)
            // Solo en Apple hay dónde elegir; en Linux y Windows las tareas van siempre en JSON.
            Section(header: Text("Almacenamiento")) {
                Picker("Guardar las tareas en", selection: $config.storageType) {
                    ForEach(StorageType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
            }
#endif
        }
        .navigationTitle("Ajustes")
    }
}

#Preview {
    SettingsView()
        .environment(AppConfig())
        .padding()
}
