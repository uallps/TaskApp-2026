import Foundation

/// Un festivo, como lo devuelve la API de Nager.Date. Con `Codable`, Swift lo crea
/// directamente a partir del JSON de la respuesta:
///
///     { "date": "2026-12-25", "localName": "Navidad", "global": true, "counties": null, ... }
struct Holiday: Codable, Equatable {
    /// El día, con el formato de la API: "2026-12-25".
    let day: String
    /// El nombre en español.
    let name: String
    /// Si es festivo en toda España.
    let isNational: Bool
    /// Si no es nacional, las comunidades donde lo es ("ES-AN", "ES-MD"...).
    let regions: [String]?

    /// Nuestros nombres a la izquierda; a la derecha, el campo del JSON del que sale cada uno.
    /// Los campos del JSON que no están aquí se ignoran.
    enum CodingKeys: String, CodingKey {
        case day = "date"
        case name = "localName"
        case isNational = "global"
        case regions = "counties"
    }

    /// Si es festivo en una comunidad: lo son los nacionales y los de esa comunidad.
    func applies(in region: String) -> Bool {
        isNational || (regions ?? []).contains(region)
    }
}
