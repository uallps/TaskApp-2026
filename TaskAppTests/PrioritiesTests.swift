// Pruebas que solo existen en los productos con la característica Prioridades.
// Igual que el código, las pruebas también forman parte de la línea de productos:
// en el producto base este fichero queda vacío al compilar.
#if Prioridades
import SwiftUI
import Testing
@testable import TaskApp

@Suite("Característica: Prioridades")
struct PrioritiesTests {

    @Test("Cada prioridad tiene su color", arguments: zip(
        [Priority.low, .medium, .high],
        [Color.green, .yellow, .red]
    ))
    func priorityColor(priority: Priority, color: Color) {
        #expect(priority.color == color)
    }
}
#endif
