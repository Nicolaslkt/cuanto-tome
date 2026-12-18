import Foundation

/// Un registro mínimo para calcular estadísticas sin depender de SwiftData (fácil de testear).
struct DrinkRecord: Equatable {
    let type: DrinkType
    let date: Date
    let cantidad: Int
    var size: BeerSize? = nil
    var kind: BeerKind? = nil
    var marca: String? = nil
    var variedad: WineVariety? = nil
}

struct MonthTotal: Identifiable, Equatable {
    let month: Int          // 1...12
    let type: DrinkType
    let total: Int
    var id: String { "\(month)-\(type.rawValue)" }
}

struct VarietyTotal: Identifiable, Equatable {
    let variedad: WineVariety
    let total: Int
    var id: WineVariety { variedad }
}

struct BrandTotal: Identifiable, Equatable {
    let marca: String
    let total: Int
    var id: String { marca }
}

enum DrinkStats {
    static func records(in year: Int, from records: [DrinkRecord], calendar: Calendar = .current) -> [DrinkRecord] {
        records.filter { calendar.component(.year, from: $0.date) == year }
    }

    static func total(_ type: DrinkType, in records: [DrinkRecord]) -> Int {
        records.filter { $0.type == type }.reduce(0) { $0 + $1.cantidad }
    }

    /// Totales por mes y tipo para un año. Siempre devuelve los 12 meses (con 0 si no hubo nada).
    static func monthlyTotals(year: Int, records: [DrinkRecord], calendar: Calendar = .current) -> [MonthTotal] {
        var buckets: [String: Int] = [:]
        for r in Self.records(in: year, from: records, calendar: calendar) {
            let m = calendar.component(.month, from: r.date)
            buckets["\(m)-\(r.type.rawValue)", default: 0] += r.cantidad
        }
        return (1...12).flatMap { m in
            DrinkType.allCases.map { t in
                MonthTotal(month: m, type: t, total: buckets["\(m)-\(t.rawValue)"] ?? 0)
            }
        }
    }

    /// Mes con más consumo total (cualquier bebida). nil si no hay nada ese año.
    static func topMonth(year: Int, records: [DrinkRecord], calendar: Calendar = .current) -> (month: Int, total: Int)? {
        let perMonth = Dictionary(grouping: monthlyTotals(year: year, records: records, calendar: calendar), by: \.month)
            .mapValues { $0.reduce(0) { $0 + $1.total } }
        guard let best = perMonth.max(by: { $0.value < $1.value || ($0.value == $1.value && $0.key > $1.key) }),
              best.value > 0 else { return nil }
        return (best.key, best.value)
    }

    /// Promedio semanal en lo que va del año (o el año entero si ya terminó).
    static func weeklyAverage(_ type: DrinkType?, year: Int, records: [DrinkRecord], now: Date = .now, calendar: Calendar = .current) -> Double {
        let yearRecords = Self.records(in: year, from: records, calendar: calendar)
        let total = type.map { Self.total($0, in: yearRecords) } ?? yearRecords.reduce(0) { $0 + $1.cantidad }
        guard let start = calendar.date(from: DateComponents(year: year, month: 1, day: 1)),
              let end = calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1)) else { return 0 }
        let until = min(max(now, start), end)
        let days = max(calendar.dateComponents([.day], from: start, to: until).day ?? 0, 1)
        return Double(total) / (Double(days) / 7.0)
    }

    /// Litros de cerveza según el tamaño de cada una (pinta = 500 ml).
    static func beerLiters(in records: [DrinkRecord]) -> Double {
        records.filter { $0.type == .cerveza }
            .reduce(0) { $0 + Double($1.cantidad) * ($1.size ?? .pinta).litros }
    }

    static func beers(by kind: BeerKind, in records: [DrinkRecord]) -> Int {
        records.filter { $0.type == .cerveza && ($0.kind ?? .tirada) == kind }.reduce(0) { $0 + $1.cantidad }
    }

    static func beers(by size: BeerSize, in records: [DrinkRecord]) -> Int {
        records.filter { $0.type == .cerveza && ($0.size ?? .pinta) == size }.reduce(0) { $0 + $1.cantidad }
    }

    static func beers(by envase: BeerContainer, in records: [DrinkRecord]) -> Int {
        records.filter { $0.type == .cerveza && ($0.size ?? .pinta).envase == envase }.reduce(0) { $0 + $1.cantidad }
    }

    /// Litros de vino (cada copa = 150 ml).
    static func wineLiters(in records: [DrinkRecord]) -> Double {
        Double(total(.vino, in: records)) * copaDeVinoLitros
    }

    static func wines(by grupo: WineGroup, in records: [DrinkRecord]) -> Int {
        records.filter { $0.type == .vino && ($0.variedad ?? .malbec).grupo == grupo }.reduce(0) { $0 + $1.cantidad }
    }

    /// Variedades de vino de mayor a menor (empate: orden de la lista).
    static func topVarieties(in records: [DrinkRecord]) -> [VarietyTotal] {
        var counts: [WineVariety: Int] = [:]
        for r in records where r.type == .vino {
            counts[r.variedad ?? .malbec, default: 0] += r.cantidad
        }
        let order = WineVariety.allCases
        return counts
            .sorted { $0.value != $1.value ? $0.value > $1.value
                : order.firstIndex(of: $0.key)! < order.firstIndex(of: $1.key)! }
            .map { VarietyTotal(variedad: $0.key, total: $0.value) }
    }

    /// Marcas industriales más tomadas, de mayor a menor (empate: orden alfabético).
    static func topBrands(in records: [DrinkRecord], limit: Int = 5) -> [BrandTotal] {
        var counts: [String: Int] = [:]
        for r in records where r.type == .cerveza && r.kind == .industrial {
            counts[r.marca ?? "Sin marca", default: 0] += r.cantidad
        }
        return counts.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
            .prefix(limit)
            .map { BrandTotal(marca: $0.key, total: $0.value) }
    }

    static func yearsWithData(_ records: [DrinkRecord], current: Int, calendar: Calendar = .current) -> [Int] {
        let years = Set(records.map { calendar.component(.year, from: $0.date) }).union([current])
        return years.sorted(by: >)
    }
}

extension DrinkEntry {
    var record: DrinkRecord {
        DrinkRecord(type: type, date: date, cantidad: cantidad, size: size, kind: kind, marca: marca, variedad: variedad)
    }
}
