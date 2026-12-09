import SwiftUI

/// El aviso de festivo en la fila de una tarea (nada, si su fecha no cae en festivo).
/// Recibe el valor, no el plugin: es una vista sencilla.
struct HolidayRowView: View {
    let holiday: Holiday?

    var body: some View {
        if let holiday {
            Text("Festivo: \(holiday.name)")
                .taskCaption(color: .orange)
        }
    }
}

#Preview("Festivo") {
    HolidayRowView(holiday: Holiday(day: "2026-12-25", name: "Navidad", isNational: true, regions: nil))
        .padding()
}

#Preview("Día normal") {
    HolidayRowView(holiday: nil)
        .padding()
}
