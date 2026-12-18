import Foundation
import SwiftData

enum DrinkType: String, Codable, CaseIterable, Identifiable {
    case cerveza
    case fernet
    case vino

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .cerveza: "Cerveza"
        case .fernet: "Fernet"
        case .vino: "Vino"
        }
    }

    var emoji: String {
        switch self {
        case .cerveza: "🍺"
        case .fernet: "🥃"
        case .vino: "🍷"
        }
    }
}

/// Una copa de vino se cuenta como 150 ml.
let copaDeVinoLitros = 0.15

enum WineGroup: String, CaseIterable, Identifiable {
    case tinto, blanco, otros

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .tinto: "Tinto"
        case .blanco: "Blanco"
        case .otros: "Rosado y espumante"
        }
    }
}

enum WineVariety: String, Codable, CaseIterable, Identifiable {
    case malbec = "Malbec"
    case cabernetSauvignon = "Cabernet Sauvignon"
    case bonarda = "Bonarda"
    case cabernetFranc = "Cabernet Franc"
    case syrah = "Syrah"
    case merlot = "Merlot"
    case pinotNoir = "Pinot Noir"
    case blend = "Blend"
    case torrontes = "Torrontés"
    case chardonnay = "Chardonnay"
    case sauvignonBlanc = "Sauvignon Blanc"
    case rosado = "Rosado"
    case espumante = "Espumante"

    var id: String { rawValue }
    var nombre: String { rawValue }

    var grupo: WineGroup {
        switch self {
        case .torrontes, .chardonnay, .sauvignonBlanc: .blanco
        case .rosado, .espumante: .otros
        default: .tinto
        }
    }
}

enum BeerContainer: String, CaseIterable, Identifiable {
    case vaso, lata, botella

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .vaso: "Vaso"
        case .lata: "Lata"
        case .botella: "Botella"
        }
    }
}

enum BeerSize: String, Codable, CaseIterable, Identifiable {
    case pinta
    case lata269, lata354, lata473, lata710
    case porron330, botella710, botella1000

    var id: String { rawValue }

    /// Para lo que se cargó antes como "jarra", que ya no existe.
    init?(stored raw: String) {
        if raw == "jarra" { self = .botella1000 } else { self.init(rawValue: raw) }
    }

    var envase: BeerContainer {
        switch self {
        case .pinta: .vaso
        case .lata269, .lata354, .lata473, .lata710: .lata
        case .porron330, .botella710, .botella1000: .botella
        }
    }

    var mililitros: Int {
        switch self {
        case .pinta: 500
        case .lata269: 269
        case .lata354: 354
        case .lata473: 473
        case .lata710: 710
        case .porron330: 330
        case .botella710: 710
        case .botella1000: 1000
        }
    }

    var litros: Double { Double(mililitros) / 1000 }

    /// Nombre completo, por ejemplo "Lata 473 ml".
    var nombre: String {
        switch self {
        case .pinta: "Pinta"
        case .porron330: "Porrón 330 ml"
        case .botella1000: "Botella 1 L"
        default: "\(envase.nombre) \(mililitros) ml"
        }
    }

    /// Texto corto para el botón dentro de su grupo (Vaso / Lata / Botella).
    var corto: String {
        switch self {
        case .pinta: "Pinta"
        case .porron330: "Porrón 330"
        case .botella1000: "1 litro"
        default: "\(mililitros)"
        }
    }
}

enum BeerKind: String, Codable, CaseIterable, Identifiable {
    case tirada      // artesanal
    case industrial  // con marca

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .tirada: "Tirada"
        case .industrial: "Industrial"
        }
    }

    var detalle: String {
        switch self {
        case .tirada: "Tirada (artesanal)"
        case .industrial: "Industrial"
        }
    }
}

@Model
final class DrinkEntry {
    /// Se guarda como String para que SwiftData lo pueda filtrar y migrar sin problemas.
    var typeRaw: String
    var date: Date
    var cantidad: Int
    // Solo para cervezas. Son opcionales para que las entradas viejas migren solas.
    var sizeRaw: String? = nil
    var kindRaw: String? = nil
    var marca: String? = nil
    // Solo para vino.
    var variedadRaw: String? = nil

    var type: DrinkType {
        get { DrinkType(rawValue: typeRaw) ?? .cerveza }
        set { typeRaw = newValue.rawValue }
    }

    /// nil para fernet. Una cerveza vieja sin dato se toma como pinta.
    var size: BeerSize? {
        guard type == .cerveza else { return nil }
        return sizeRaw.flatMap { BeerSize(stored: $0) } ?? .pinta
    }

    /// nil para fernet. Una cerveza vieja sin dato se toma como tirada.
    var kind: BeerKind? {
        guard type == .cerveza else { return nil }
        return kindRaw.flatMap(BeerKind.init(rawValue:)) ?? .tirada
    }

    /// nil si no es vino. Un vino sin dato se toma como malbec.
    var variedad: WineVariety? {
        guard type == .vino else { return nil }
        return variedadRaw.flatMap(WineVariety.init(rawValue:)) ?? .malbec
    }

    init(type: DrinkType,
         date: Date = .now,
         cantidad: Int = 1,
         size: BeerSize? = nil,
         kind: BeerKind? = nil,
         marca: String? = nil,
         variedad: WineVariety? = nil) {
        self.typeRaw = type.rawValue
        self.date = date
        self.cantidad = cantidad
        if type == .cerveza {
            let k = kind ?? .tirada
            self.sizeRaw = (size ?? .pinta).rawValue
            self.kindRaw = k.rawValue
            let m = marca?.trimmingCharacters(in: .whitespacesAndNewlines)
            self.marca = (k == .industrial && m?.isEmpty == false) ? m : nil
        }
        if type == .vino {
            self.variedadRaw = (variedad ?? .malbec).rawValue
        }
    }

    /// Texto corto para listas, por ejemplo "Lata 473 ml · Imperial" o "Pinta · Tirada".
    var descripcion: String {
        if let variedad { return "Copa · \(variedad.nombre)" }
        guard let size, let kind else { return type.nombre }
        let segundo = kind == .industrial ? (marca ?? kind.nombre) : kind.nombre
        return "\(size.nombre) · \(segundo)"
    }
}
