import SwiftUI

/// El aviso de festivo en el detalle de una tarea, debajo de su fecha de vencimiento.
struct HolidayDetailView: View {
    let holiday: Holiday?

    var body: some View {
        if let holiday {
            Text("Ese día es festivo: \(holiday.name)")
                .foregroundColor(.orange)
        }
    }
}

#Preview {
    Form {
        HolidayDetailView(holiday: Holiday(day: "2026-12-25", name: "Navidad", isNational: true, regions: nil))
    }
    .padding()
}
