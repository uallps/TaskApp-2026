# TaskApp 2026

Ejemplo del profesor de la asignatura Líneas de Productos Software (UAL), curso 2026-27.
Cada sesión tiene una etiqueta con el estado del código al terminarla (`sesion-3`, `sesion-4`, ...):

```sh
git clone https://github.com/uallps/TaskApp-2026.git
cd TaskApp-2026
git checkout sesion-3
```

El mismo código de la carpeta `TaskApp/` funciona en los tres sistemas:

| Sistema | Cómo se ejecuta | Interfaz |
|---|---|---|
| macOS | Abrir `TaskApp.xcodeproj` en Xcode y pulsar ▶ | SwiftUI de Apple |
| Linux | `swift run TaskApp` (necesita `libgtk-4-dev` y `libfontconfig-dev`) | [SwiftOpenUI](https://github.com/uallps/SwiftOpenUI) con GTK 4 |
| Windows | `swift run TaskApp` | SwiftOpenUI con Win32 |

En Linux y Windows, `Package.swift` añade un módulo llamado `SwiftUI` (carpeta `Compat/`)
que reexporta SwiftOpenUI, así que `import SwiftUI` funciona sin cambiar el código.

## Productos (desde la sesión 4)

| Producto | Xcode (Mac) | Linux y Windows |
|---|---|---|
| Base | scheme `TaskApp` | `swift run TaskApp` |
| Con prioridades | scheme `TaskApp Prioridades` (target con `Prioridades` en *Active Compilation Conditions*) | `swift run --traits Prioridades TaskApp` |
| Premium (prioridades, fechas de vencimiento y festivos) | scheme `TaskApp Premium` (`Premium Prioridades FechasVencimiento Festivos`) | `swift run --traits Premium TaskApp` |

## Almacenamiento (desde la sesión 7)

Las tareas se guardan detrás del protocolo `StorageProvider`, con dos alternativas (solo una activa):

| Alternativa | Dónde | Cómo se elige |
|---|---|---|
| JSON | `tasks.json` en la carpeta Documentos | Por defecto, en los tres sistemas |
| SwiftData | `TaskApp.store` en Application Support | Ajustes → Almacenamiento (solo macOS e iOS) |

SwiftData solo existe en los sistemas de Apple: su código está dentro de `#if canImport(SwiftData)`,
así que en Linux y Windows no se compila y la app guarda siempre en JSON.

## Plugins (desde la sesión 7; registro por manifiesto desde la sesión 11)

Las características opcionales que traen datos o vistas propias son plugins (`TaskApp/Features/`).
El núcleo no nombra ninguno: habla con `PluginRegistry`.

| Plugin | Característica (trait) | Qué aporta | Requiere |
|---|---|---|---|
| `DueDatePlugin` | `FechasVencimiento` | Fecha de vencimiento de cada tarea, en `due-dates.json` | — |
| `HolidaysPlugin` | `Festivos` | Avisa si la tarea vence en festivo; los festivos los pide a la API pública [Nager.Date](https://date.nager.at) | `DueDatePlugin` |

`TaskApp/Application/PluginManifest.swift` es el único fichero que nombra los plugins: la lista de
tipos del producto, con un `#if` por característica. Al arrancar, el registro comprueba que cada
plugin tiene los que requiere (`requires`), los crea en ese orden y les pasa un `PluginContext`.
La misma restricción se comprueba en tres momentos: al configurar (el trait `Festivos` activa
`FechasVencimiento` en `Package.swift`), al compilar (`#error` en el manifiesto) y al arrancar o
probar (el registro lanza `PluginError`).

Para añadir un plugin: una carpeta en `Features/`, una clase que cumpla `FeaturePlugin`
(`DataPlugin`, `ViewPlugin` o las dos) con su `init(context:)`, y un bloque `#if` en el manifiesto.

En macOS la app va en un sandbox: el producto Premium tiene activado *Outgoing Connections (Client)*
para poder pedir los festivos. En Linux, el paquete descargado necesita `libcurl4` además de GTK 4.

## Pruebas (desde la sesión 10)

Las pruebas están en `TaskAppTests/`, con Swift Testing. Se ejecutan una vez por producto:

| Dónde | Cómo |
|---|---|
| Xcode | `Cmd+U` con el scheme `TaskApp` (producto base) |
| Mac, otro producto | `xcodebuild test -project TaskApp.xcodeproj -scheme TaskApp -destination 'platform=macOS' SWIFT_ACTIVE_COMPILATION_CONDITIONS="DEBUG Premium Prioridades FechasVencimiento Festivos"` |
| Linux y Windows | `swift test` (base) o `swift test --traits Premium` |

Los cambios entran en `main` por pull request. El pipeline prueba y compila los nueve productos
(tres productos en tres sistemas) y comenta en el PR con los enlaces de descarga de los paquetes.
