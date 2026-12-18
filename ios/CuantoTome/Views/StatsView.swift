import SwiftUI
import SwiftData
import Charts

struct StatsView: View {
    @Query(sort: \DrinkEntry.date) private var entries: [DrinkEntry]
    @State private var year = Calendar.current.component(.year, from: .now)
    /// 0 → 1 para que las barras crezcan al entrar o al cambiar de año.
    @State private var progress: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Tope fijo del eje Y, así las barras crecen en vez de reescalarse.
    private var maxMonth: Int {
        max(Dictionary(grouping: monthly, by: \.month).values.map { $0.reduce(0) { $0 + $1.total } }.max() ?? 0, 1)
    }

    private func growBars() {
        if reduceMotion { progress = 1; return }
        progress = 0
        withAnimation(.spring(duration: 0.9, bounce: 0.3).delay(0.1)) { progress = 1 }
    }

    private var records: [DrinkRecord] { entries.map(\.record) }
    private var yearRecords: [DrinkRecord] { DrinkStats.records(in: year, from: records) }
    private var monthly: [MonthTotal] { DrinkStats.monthlyTotals(year: year, records: records) }

    private func litros(_ type: DrinkType) -> Double? {
        switch type {
        case .cerveza: DrinkStats.beerLiters(in: yearRecords)
        case .vino: DrinkStats.wineLiters(in: yearRecords)
        case .fernet: nil
        }
    }

    private static let monthNames = Calendar.current.shortMonthSymbols

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        ForEach(DrinkType.allCases) { type in
                            TotalTile(type: type,
                                      total: DrinkStats.total(type, in: yearRecords),
                                      weekly: DrinkStats.weeklyAverage(type, year: year, records: records),
                                      litros: litros(type))
                        }
                    }
                    if let top = DrinkStats.topMonth(year: year, records: records) {
                        LabeledContent("Mes más fuerte", value: "\(Calendar.current.monthSymbols[top.month - 1].capitalized) (\(top.total))")
                    }
                } header: {
                    SectionTitle("Total del año")
                }
                .listRowBackground(Theme.card)

                if DrinkStats.total(.cerveza, in: yearRecords) > 0 {
                    Section {
                        SegmentBar(parts: BeerKind.allCases.map {
                            ($0.nombre, DrinkStats.beers(by: $0, in: yearRecords), $0.color)
                        }, showPercent: true)
                        SegmentBar(parts: BeerContainer.allCases.map {
                            ($0.nombre, DrinkStats.beers(by: $0, in: yearRecords), $0.color)
                        })
                    } header: {
                        SectionTitle("Cervezas: tipo y envase")
                    }
                    .listRowBackground(Theme.card)

                    Section {
                        let maxSize = BeerSize.allCases.map { DrinkStats.beers(by: $0, in: yearRecords) }.max() ?? 1
                        ForEach(BeerSize.allCases) { s in
                            let n = DrinkStats.beers(by: s, in: yearRecords)
                            if n > 0 {
                                RankRow(nombre: s.nombre, valor: "\(n)", fraccion: Double(n) / Double(maxSize), color: s.envase.color)
                            }
                        }
                    } header: {
                        SectionTitle("Por tamaño")
                    }
                    .listRowBackground(Theme.card)

                    let marcas = DrinkStats.topBrands(in: yearRecords)
                    if !marcas.isEmpty {
                        Section {
                            ForEach(marcas) { item in
                                RankRow(nombre: item.marca, valor: "\(item.total)",
                                        fraccion: Double(item.total) / Double(marcas[0].total), color: Palette.cerveza)
                            }
                        } header: {
                            SectionTitle("Marcas industriales más tomadas")
                        }
                        .listRowBackground(Theme.card)
                    }
                }

                let variedades = DrinkStats.topVarieties(in: yearRecords)
                if !variedades.isEmpty {
                    Section {
                        SegmentBar(parts: WineGroup.allCases.map {
                            ($0.nombre, DrinkStats.wines(by: $0, in: yearRecords), $0.color)
                        })
                        ForEach(variedades) { item in
                            RankRow(nombre: item.variedad.nombre,
                                    valor: "\(item.total) \(item.total == 1 ? "copa" : "copas")",
                                    fraccion: Double(item.total) / Double(variedades[0].total),
                                    color: item.variedad.grupo.color)
                        }
                    } header: {
                        SectionTitle("Vino: variedades")
                    }
                    .listRowBackground(Theme.card)
                }

                Section {
                    Chart(monthly) { item in
                        BarMark(
                            x: .value("Mes", Self.monthNames[item.month - 1]),
                            y: .value("Cantidad", Double(item.total) * progress)
                        )
                        .foregroundStyle(by: .value("Bebida", item.type.nombre))
                    }
                    .chartForegroundStyleScale([
                        DrinkType.cerveza.nombre: DrinkType.cerveza.color,
                        DrinkType.fernet.nombre: DrinkType.fernet.color,
                        DrinkType.vino.nombre: DrinkType.vino.color,
                    ])
                    .chartYScale(domain: 0...Double(maxMonth))
                    .chartXAxis {
                        AxisMarks { _ in
                            AxisValueLabel().foregroundStyle(Theme.sub)
                        }
                    }
                    .chartYAxis {
                        AxisMarks { _ in
                            AxisGridLine().foregroundStyle(.white.opacity(0.12))
                            AxisValueLabel().foregroundStyle(Theme.sub)
                        }
                    }
                    .frame(height: 220)
                    .padding(.vertical, 8)

                    ForEach(1...12, id: \.self) { m in
                        let items = monthly.filter { $0.month == m }
                        let total = items.reduce(0) { $0 + $1.total }
                        if total > 0 {
                            HStack {
                                Text(Calendar.current.monthSymbols[m - 1].capitalized)
                                Spacer()
                                ForEach(items) { item in
                                    HStack(spacing: 3) {
                                        Text(item.type.emoji).font(.title3)
                                        Text("\(item.total)").fontWeight(.semibold)
                                    }
                                    .monospacedDigit()
                                    .frame(minWidth: 56, alignment: .trailing)
                                }
                            }
                        }
                    }
                } header: {
                    SectionTitle("Por mes")
                }
                .listRowBackground(Theme.card)
            }
            .gameBackground()
            .navigationTitle("Estadísticas")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    YearPicker(year: $year,
                               years: DrinkStats.yearsWithData(records, current: Calendar.current.component(.year, from: .now)))
                }
            }
            .onAppear(perform: growBars)
            .onChange(of: year) { growBars() }
        }
    }
}

private struct TotalTile: View {
    let type: DrinkType
    let total: Int
    let weekly: Double
    let litros: Double?

    var body: some View {
        VStack(spacing: 4) {
            Text(type.emoji).font(.title)
            CountUpText(value: total)
                .font(.display(40, relativeTo: .largeTitle))
                .foregroundStyle(type.tileColor)
                .monospacedDigit()
            Text(type.nombre.uppercased())
                .font(.display(17, relativeTo: .subheadline))
                .foregroundStyle(.white)
            if let litros {
                Text("\(litros, format: .number.precision(.fractionLength(0...1))) litros")
                    .font(.footnote)
                    .foregroundStyle(Theme.sub)
            }
            Text("\(weekly, format: .number.precision(.fractionLength(1))) por semana")
                .font(.footnote)
                .foregroundStyle(Theme.sub)
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .top) {
            Capsule().fill(type.color).frame(height: 3).padding(.horizontal, 8)
        }
    }
}

/// Barra partida en varias partes (por ejemplo tirada/industrial o vaso/lata/botella),
/// con el nombre y el número de cada una abajo. Se llena con una animación al aparecer.
private struct SegmentBar: View {
    let parts: [(nombre: String, total: Int, color: Color)]
    var showPercent = false

    @State private var fill: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var suma: Int { max(parts.reduce(0) { $0 + $1.total }, 1) }
    private func pct(_ n: Int) -> Int { Int((Double(n) / Double(suma) * 100).rounded()) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                HStack(spacing: 0) {
                    ForEach(parts.indices, id: \.self) { i in
                        parts[i].color.frame(width: geo.size.width * fill * CGFloat(parts[i].total) / CGFloat(suma))
                    }
                }
            }
            .frame(height: 12)
            .background(Color.white.opacity(0.12))
            .clipShape(Capsule())
            HStack {
                ForEach(parts.indices, id: \.self) { i in
                    if i > 0 { Spacer(minLength: 4) }
                    HStack(spacing: 4) {
                        Circle().fill(parts[i].color).frame(width: 8, height: 8)
                        Text(showPercent ? "\(parts[i].nombre) \(parts[i].total) (\(pct(parts[i].total))%)"
                                         : "\(parts[i].nombre) \(parts[i].total)")
                    }
                }
            }
            .font(.subheadline)
            .foregroundStyle(Theme.sub)
            .monospacedDigit()
        }
        .padding(.vertical, 4)
        .onAppear {
            if reduceMotion { fill = 1; return }
            fill = 0
            withAnimation(.easeOut(duration: 0.9).delay(0.15)) { fill = 1 }
        }
    }
}

/// Fila de ranking: nombre, número y una barrita del color de la bebida que crece al aparecer.
private struct RankRow: View {
    let nombre: String
    let valor: String
    let fraccion: Double
    let color: Color

    @State private var fill: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(nombre)
                Spacer()
                Text(valor).monospacedDigit().foregroundStyle(Theme.sub)
            }
            GeometryReader { geo in
                Capsule().fill(color)
                    .frame(width: max(geo.size.width * fill * fraccion, 4))
            }
            .frame(height: 5)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .onAppear {
            if reduceMotion { fill = 1; return }
            fill = 0
            withAnimation(.easeOut(duration: 0.9).delay(0.15)) { fill = 1 }
        }
    }
}

/// Selector de año: una píldora sólida (nada translúcido, así no se ve borrosa)
/// que abre un menú con los años que tienen datos.
private struct YearPicker: View {
    @Binding var year: Int
    let years: [Int]

    var body: some View {
        Menu {
            Picker("Año", selection: $year) {
                ForEach(years, id: \.self) { Text(String($0)).tag($0) }
            }
        } label: {
            HStack(spacing: 6) {
                Text(String(year))
                    .font(.body.weight(.bold))
                    .monospacedDigit()
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.accent)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color(hex: 0x123A7A), in: Capsule())
            .overlay(Capsule().stroke(Theme.accent.opacity(0.4), lineWidth: 1))
        }
        .menuOrder(.fixed)
        .accessibilityLabel("Año \(year). Cambiar año")
    }
}
