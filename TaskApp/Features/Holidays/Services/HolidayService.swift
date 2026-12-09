import Foundation
// En Linux y Windows, URLSession vive en un módulo aparte de Foundation.
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// De dónde salen los festivos. El plugin solo conoce este protocolo: la app usa
/// el servicio de red y las pruebas un doble que no sale a internet.
protocol HolidayService {
    /// Los festivos de un año.
    func holidays(year: Int) async throws -> [Holiday]
}

/// El servidor ha respondido, pero no con un 200 (por ejemplo, 404 si el país no existe).
struct HolidayServiceError: Error, Equatable {
    let statusCode: Int
}

/// Pide los festivos a la API pública de Nager.Date (https://date.nager.at), sin clave:
///
///     GET https://date.nager.at/api/v3/PublicHolidays/2026/ES
final class NagerHolidayService: HolidayService {
    private let countryCode: String
    private let session: URLSession

    init(countryCode: String = "ES", session: URLSession = .shared) {
        self.countryCode = countryCode
        self.session = session
    }

    func holidays(year: Int) async throws -> [Holiday] {
        let url = URL(string: "https://date.nager.at/api/v3/PublicHolidays/\(year)/\(countryCode)")!
        // `await`: la función se queda aquí esperando la respuesta sin bloquear la interfaz.
        // `try`: sin red, lanza un error y no sigue.
        let (data, response) = try await session.data(from: url)
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard statusCode == 200 else {
            throw HolidayServiceError(statusCode: statusCode)
        }
        return try JSONDecoder().decode([Holiday].self, from: data)
    }
}
