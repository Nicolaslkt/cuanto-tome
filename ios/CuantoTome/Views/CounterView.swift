import SwiftUI
import SwiftData

struct CounterView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \DrinkEntry.date, order: .reverse) private var entries: [DrinkEntry]

    @State private var lastAdded: DrinkEntry?
    @State private var addCount = 0
    @State private var sheetType: DrinkType?

    @AppStorage("beer.size") private var lastSize = BeerSize.pinta.rawValue
    @AppStorage("beer.kind") private var lastKind = BeerKind.tirada.rawValue
    @AppStorage("beer.marca") private var lastMarca = ""

    private var lastBeer: (size: BeerSize, kind: BeerKind, marca: String) {
        (BeerSize(stored: lastSize) ?? .pinta, BeerKind(rawValue: lastKind) ?? .tirada, lastMarca)
    }

    private var lastBeerText: String {
        let b = lastBeer
        let segundo = b.kind == .industrial ? (b.marca.isEmpty ? "industrial" : b.marca) : "tirada"
        return "\(b.size.nombre.lowercased()) \(segundo)"
    }

    private var currentYear: Int { Calendar.current.component(.year, from: .now) }

    private var records: [DrinkRecord] { entries.map(\.record) }

    private func todayCount(_ type: DrinkType) -> Int {
        DrinkStats.total(type, in: records.filter { Calendar.current.isDateInToday($0.date) })
    }

    private func yearCount(_ type: DrinkType) -> Int {
        DrinkStats.total(type, in: DrinkStats.records(in: currentYear, from: records))
    }

    private func subtitle(_ type: DrinkType) -> String {
        let base = "Hoy: \(todayCount(type)) · Año: \(yearCount(type))"
        let yearRecords = DrinkStats.records(in: currentYear, from: records)
        let litros: Double
        switch type {
        case .cerveza: litros = DrinkStats.beerLiters(in: yearRecords)
        case .vino: litros = DrinkStats.wineLiters(in: yearRecords)
        case .fernet: return base
        }
        return base + "\n\(litros.formatted(.number.precision(.fractionLength(0...1)))) litros en el año"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                ForEach(DrinkType.allCases) { type in
                    DrinkButton(type: type, subtitle: subtitle(type)) {
                        if type == .fernet {
                            add(DrinkEntry(type: .fernet))
                        } else {
                            sheetType = type
                        }
                    }
                }

                Button {
                    let b = lastBeer
                    add(DrinkEntry(type: .cerveza, size: b.size, kind: b.kind, marca: b.marca))
                } label: {
                    Label("Otra \(lastBeerText)", systemImage: "bolt.fill")
                }
                .buttonStyle(PillButtonStyle())

                if let lastAdded {
                    Button(role: .destructive) {
                        undo(lastAdded)
                    } label: {
                        Label("Deshacer \(lastAdded.descripcion.lowercased())", systemImage: "arrow.uturn.backward")
                    }
                    .buttonStyle(PillButtonStyle(prominent: false))
                    .transition(.opacity)
                }

                VStack(spacing: 2) {
                    CountUpText(value: records.filter { Calendar.current.component(.year, from: $0.date) == currentYear }.reduce(0) { $0 + $1.cantidad })
                        .font(.display(72, relativeTo: .largeTitle))
                        .foregroundStyle(.white)
                    Text("tragos en \(String(currentYear))")
                        .font(.subheadline)
                        .foregroundStyle(Theme.sub)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(.ultraThinMaterial.opacity(0.6), in: RoundedRectangle(cornerRadius: 20))
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.cardBorder, lineWidth: 1))

                Spacer()
            }
            .padding()
            .background(Theme.background.ignoresSafeArea())
            .animation(.default, value: lastAdded?.id)
            .sensoryFeedback(.impact(weight: .medium), trigger: addCount)
            .navigationTitle("¿Cuánto tomé?")
            .sheet(item: $sheetType) { type in
                AddEntryView(mode: .quick, type: type) { entry in
                    lastAdded = entry
                    addCount += 1
                }
            }
        }
    }

    private func add(_ entry: DrinkEntry) {
        context.insert(entry)
        lastAdded = entry
        addCount += 1
    }

    private func undo(_ entry: DrinkEntry) {
        context.delete(entry)
        lastAdded = nil
    }
}

private struct DrinkButton: View {
    let type: DrinkType
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Text(type.emoji)
                    .font(.system(size: 42))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("+1 \(type.nombre)".uppercased())
                        .font(.display(28))
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Theme.sub)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.numericText())
                }
                Spacer()
                Image(systemName: "plus")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.navy)
                    .frame(width: 44, height: 44)
                    .background(type.color, in: Circle())
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(GlassCardStyle(accent: type.color))
        .accessibilityLabel("Sumar \(type.nombre.lowercased()). \(subtitle)")
    }
}

/// Tarjeta de vidrio con una franja de color a la izquierda; se achica un poco al tocarla.
private struct GlassCardStyle: ButtonStyle {
    let accent: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                LinearGradient(colors: [accent.opacity(0.26), .clear], startPoint: .leading, endPoint: .trailing),
                in: RoundedRectangle(cornerRadius: 20))
            .background(.ultraThinMaterial.opacity(0.6), in: RoundedRectangle(cornerRadius: 20))
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
            .overlay(alignment: .leading) {
                UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 20)
                    .fill(accent)
                    .frame(width: 4)
            }
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.cardBorder, lineWidth: 1))
            .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

extension DrinkType {
    var color: Color {
        switch self {
        case .cerveza: Palette.cerveza
        case .fernet: Palette.fernet
        case .vino: Palette.vino
        }
    }
}
