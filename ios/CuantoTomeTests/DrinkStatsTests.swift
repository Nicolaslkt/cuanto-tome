import XCTest
@testable import CuantoTome

final class DrinkStatsTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Argentina/Buenos_Aires")!
        return c
    }()

    private func d(_ y: Int, _ m: Int, _ day: Int, _ h: Int = 22) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: day, hour: h))!
    }

    private lazy var sample: [DrinkRecord] = [
        DrinkRecord(type: .cerveza, date: d(2026, 1, 10), cantidad: 2),
        DrinkRecord(type: .fernet, date: d(2026, 1, 10), cantidad: 1),
        DrinkRecord(type: .cerveza, date: d(2026, 3, 5), cantidad: 1),
        DrinkRecord(type: .fernet, date: d(2026, 3, 6), cantidad: 4),
        DrinkRecord(type: .cerveza, date: d(2025, 12, 31, 23), cantidad: 5),
    ]

    func testYearFilterExcludesOtherYears() {
        XCTAssertEqual(DrinkStats.records(in: 2026, from: sample, calendar: cal).count, 4)
    }

    func testTotalsByType() {
        let y = DrinkStats.records(in: 2026, from: sample, calendar: cal)
        XCTAssertEqual(DrinkStats.total(.cerveza, in: y), 3)
        XCTAssertEqual(DrinkStats.total(.fernet, in: y), 5)
    }

    func testMonthlyTotalsAlwaysHas12MonthsPerType() {
        let m = DrinkStats.monthlyTotals(year: 2026, records: sample, calendar: cal)
        XCTAssertEqual(m.count, 12 * DrinkType.allCases.count)
        XCTAssertEqual(m.first { $0.month == 1 && $0.type == .cerveza }?.total, 2)
        XCTAssertEqual(m.first { $0.month == 3 && $0.type == .fernet }?.total, 4)
        XCTAssertEqual(m.first { $0.month == 7 && $0.type == .fernet }?.total, 0)
    }

    func testTopMonth() {
        let top = DrinkStats.topMonth(year: 2026, records: sample, calendar: cal)
        XCTAssertEqual(top?.month, 3)
        XCTAssertEqual(top?.total, 5)
        XCTAssertNil(DrinkStats.topMonth(year: 2020, records: sample, calendar: cal))
    }

    func testWeeklyAverageForFinishedYear() {
        // 2025 tiene 365 días = 52.14 semanas; 5 cervezas.
        let avg = DrinkStats.weeklyAverage(.cerveza, year: 2025, records: sample, now: d(2026, 6, 1), calendar: cal)
        XCTAssertEqual(avg, 5.0 / (365.0 / 7.0), accuracy: 0.001)
    }

    func testYearsWithDataIncludesCurrentYear() {
        XCTAssertEqual(DrinkStats.yearsWithData(sample, current: 2027, calendar: cal), [2027, 2026, 2025])
    }

    // MARK: - Tamaños, envases, tirada / industrial

    private lazy var beers: [DrinkRecord] = [
        DrinkRecord(type: .cerveza, date: d(2026, 5, 1), cantidad: 2, size: .pinta, kind: .tirada),
        DrinkRecord(type: .cerveza, date: d(2026, 5, 2), cantidad: 1, size: .botella1000, kind: .industrial, marca: "Imperial"),
        DrinkRecord(type: .cerveza, date: d(2026, 5, 3), cantidad: 3, size: .lata473, kind: .industrial, marca: "Imperial"),
        DrinkRecord(type: .cerveza, date: d(2026, 5, 4), cantidad: 1, size: .lata710, kind: .industrial, marca: "Andes"),
        DrinkRecord(type: .cerveza, date: d(2026, 5, 5), cantidad: 1, kind: .industrial),
        DrinkRecord(type: .fernet, date: d(2026, 5, 5), cantidad: 2),
    ]

    func testBeerLitersUsesEachSize() {
        // 2×0,5 + 1×1 + 3×0,473 + 1×0,71 + 1×0,5 (sin tamaño = pinta) = 4,629
        XCTAssertEqual(DrinkStats.beerLiters(in: beers), 4.629, accuracy: 0.0001)
    }

    func testBeersByKindAndSize() {
        XCTAssertEqual(DrinkStats.beers(by: .tirada, in: beers), 2)
        XCTAssertEqual(DrinkStats.beers(by: .industrial, in: beers), 6)
        XCTAssertEqual(DrinkStats.beers(by: .pinta, in: beers), 3)
        XCTAssertEqual(DrinkStats.beers(by: .lata473, in: beers), 3)
        XCTAssertEqual(DrinkStats.beers(by: BeerContainer.vaso, in: beers), 3)
        XCTAssertEqual(DrinkStats.beers(by: BeerContainer.lata, in: beers), 4)
        XCTAssertEqual(DrinkStats.beers(by: BeerContainer.botella, in: beers), 1)
    }

    func testTopBrands() {
        XCTAssertEqual(DrinkStats.topBrands(in: beers), [
            BrandTotal(marca: "Imperial", total: 4),
            BrandTotal(marca: "Andes", total: 1),
            BrandTotal(marca: "Sin marca", total: 1),
        ])
    }

    func testEntryDefaultsForBeerAndFernet() {
        let beer = DrinkEntry(type: .cerveza, size: .lata473, kind: .industrial, marca: "  Patagonia ")
        XCTAssertEqual(beer.size, .lata473)
        XCTAssertEqual(beer.kind, .industrial)
        XCTAssertEqual(beer.marca, "Patagonia")
        XCTAssertEqual(beer.descripcion, "Lata 473 ml · Patagonia")

        let tirada = DrinkEntry(type: .cerveza, kind: .tirada, marca: "Imperial")
        XCTAssertNil(tirada.marca, "Una tirada no guarda marca")
        XCTAssertEqual(tirada.descripcion, "Pinta · Tirada")

        let vieja = DrinkEntry(type: .cerveza)
        vieja.sizeRaw = "jarra"
        XCTAssertEqual(vieja.size, .botella1000, "La jarra vieja pasa a botella de 1 litro")

        let fernet = DrinkEntry(type: .fernet)
        XCTAssertNil(fernet.size)
        XCTAssertNil(fernet.kind)
        XCTAssertEqual(fernet.descripcion, "Fernet")
    }

    // MARK: - Vino

    private lazy var wines: [DrinkRecord] = [
        DrinkRecord(type: .vino, date: d(2026, 6, 1), cantidad: 2, variedad: .malbec),
        DrinkRecord(type: .vino, date: d(2026, 6, 2), cantidad: 1, variedad: .torrontes),
        DrinkRecord(type: .vino, date: d(2026, 6, 3), cantidad: 1, variedad: .malbec),
        DrinkRecord(type: .vino, date: d(2026, 6, 4), cantidad: 1, variedad: .espumante),
        DrinkRecord(type: .fernet, date: d(2026, 6, 4), cantidad: 3),
    ]

    func testWineLitersAndGroups() {
        XCTAssertEqual(DrinkStats.wineLiters(in: wines), 5 * 0.15, accuracy: 0.0001)
        XCTAssertEqual(DrinkStats.wines(by: .tinto, in: wines), 3)
        XCTAssertEqual(DrinkStats.wines(by: .blanco, in: wines), 1)
        XCTAssertEqual(DrinkStats.wines(by: .otros, in: wines), 1)
    }

    func testTopVarietiesSortedByCountThenListOrder() {
        XCTAssertEqual(DrinkStats.topVarieties(in: wines), [
            VarietyTotal(variedad: .malbec, total: 3),
            VarietyTotal(variedad: .torrontes, total: 1),
            VarietyTotal(variedad: .espumante, total: 1),
        ])
    }

    func testWineEntry() {
        let copa = DrinkEntry(type: .vino, variedad: .cabernetFranc)
        XCTAssertEqual(copa.variedad, .cabernetFranc)
        XCTAssertNil(copa.size)
        XCTAssertEqual(copa.descripcion, "Copa · Cabernet Franc")
        XCTAssertNil(DrinkEntry(type: .cerveza).variedad)
    }
}
