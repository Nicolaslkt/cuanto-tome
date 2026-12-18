import SwiftUI
import SwiftData

/// Sirve para dos cosas:
/// - `.quick`: al tocar +1 Cerveza, elegís tamaño, tipo y marca y se suma ahora.
/// - `.manual`: desde el historial, para cargar algo que te olvidaste (con fecha).
struct AddEntryView: View {
    enum Mode { case quick, manual }

    let mode: Mode
    let onAdd: (DrinkEntry) -> Void

    init(mode: Mode, type: DrinkType = .cerveza, onAdd: @escaping (DrinkEntry) -> Void = { _ in }) {
        self.mode = mode
        self.onAdd = onAdd
        _type = State(initialValue: type)
    }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var entries: [DrinkEntry]

    // Lo último que elegiste para una cerveza, así la próxima es un toque.
    @AppStorage("beer.size") private var lastSize = BeerSize.pinta.rawValue
    @AppStorage("beer.kind") private var lastKind = BeerKind.tirada.rawValue
    @AppStorage("beer.marca") private var lastMarca = ""
    @AppStorage("wine.variedad") private var lastVariedad = WineVariety.malbec.rawValue

    @State private var type: DrinkType = .cerveza
    @State private var size: BeerSize = .pinta
    @State private var kind: BeerKind = .tirada
    @State private var marca = ""
    @State private var variedad: WineVariety = .malbec
    @State private var date: Date = .now
    @State private var cantidad = 1
    @State private var loaded = false

    private static let marcasConocidas = ["Imperial", "Andes", "Stella Artois", "Heineken", "Patagonia", "Corona"]

    /// Las marcas que más usás primero, después las conocidas.
    private var sugerencias: [String] {
        var counts: [String: Int] = [:]
        for e in entries { if let m = e.marca { counts[m, default: 0] += e.cantidad } }
        for m in Self.marcasConocidas where counts[m] == nil { counts[m] = 0 }
        return counts.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
            .prefix(6).map(\.key)
    }

    private var resumen: String {
        if type == .fernet { return "fernet" }
        if type == .vino { return "\(cantidad > 1 ? "copas" : "copa") de \(variedad.nombre.lowercased())" }
        let segundo = kind == .industrial ? (marca.isEmpty ? "industrial" : marca) : "tirada"
        return "\(size.nombre.lowercased()) \(segundo)"
    }

    var body: some View {
        NavigationStack {
            Form {
                if mode == .manual {
                    Picker("Bebida", selection: $type) {
                        ForEach(DrinkType.allCases) { t in
                            Text("\(t.emoji) \(t.nombre)").tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if type == .cerveza {
                    Section {
                        ForEach(BeerContainer.allCases) { envase in
                            HStack {
                                Text(envase.nombre)
                                    .foregroundStyle(Theme.sub)
                                    .frame(width: 64, alignment: .leading)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack {
                                        ForEach(BeerSize.allCases.filter { $0.envase == envase }) { s in
                                            Button(s.corto) { size = s }
                                                .buttonStyle(.bordered)
                                                .tint(s == size ? Theme.accent : .white)
                                        }
                                    }
                                }
                            }
                        }
                    } header: {
                        SectionTitle("Tamaño")
                    }
                    .listRowBackground(Theme.card)
                    Section {
                        Picker("Tipo", selection: $kind) {
                            ForEach(BeerKind.allCases) { Text($0.detalle).tag($0) }
                        }
                        .pickerStyle(.segmented)

                        if kind == .industrial {
                            TextField("Marca (ej. Imperial)", text: $marca)
                                .textInputAutocapitalization(.words)
                                .autocorrectionDisabled()
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack {
                                    ForEach(sugerencias, id: \.self) { m in
                                        Button(m) { marca = m }
                                            .buttonStyle(.bordered)
                                            .tint(m == marca ? Theme.accent : .white)
                                    }
                                }
                            }
                        }
                    } header: {
                        SectionTitle("Tipo")
                    }
                    .listRowBackground(Theme.card)
                }

                if type == .vino {
                    Section {
                        ForEach(WineGroup.allCases) { grupo in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(grupo.nombre)
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.sub)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack {
                                        ForEach(WineVariety.allCases.filter { $0.grupo == grupo }) { v in
                                            Button(v.nombre) { variedad = v }
                                                .buttonStyle(.bordered)
                                                .tint(v == variedad ? Theme.accent : .white)
                                        }
                                    }
                                }
                            }
                        }
                    } header: {
                        SectionTitle("Variedad")
                    }
                    .listRowBackground(Theme.card)
                }

                Section {
                    if mode == .manual {
                        DatePicker("Cuándo", selection: $date, in: ...Date.now)
                    }
                    Stepper("Cantidad: \(cantidad)", value: $cantidad, in: 1...30)
                }
                .listRowBackground(Theme.card)

                Section {
                    Button(action: guardar) {
                        Text("Sumar \(cantidad > 1 ? "\(cantidad) × " : "")\(resumen)".uppercased())
                            .font(.display(22, relativeTo: .headline))
                            .padding(.vertical, 6)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    .foregroundStyle(Theme.navy)
                    .listRowInsets(EdgeInsets())
                }
                .listRowBackground(Color.clear)
            }
            .gameBackground()
            .navigationTitle(mode == .manual ? "Cargar a mano" : (type == .vino ? "Sumar copa de vino" : "Sumar cerveza"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .onAppear {
                guard !loaded else { return }
                loaded = true
                size = BeerSize(stored: lastSize) ?? .pinta
                kind = BeerKind(rawValue: lastKind) ?? .tirada
                marca = lastMarca
                variedad = WineVariety(rawValue: lastVariedad) ?? .malbec
            }
        }
        .presentationDetents([.large])
    }

    private func guardar() {
        let entry = DrinkEntry(type: type,
                               date: mode == .manual ? min(date, .now) : .now,
                               cantidad: cantidad,
                               size: size,
                               kind: kind,
                               marca: marca,
                               variedad: variedad)
        context.insert(entry)
        if type == .cerveza {
            lastSize = size.rawValue
            lastKind = kind.rawValue
            lastMarca = marca.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if type == .vino {
            lastVariedad = variedad.rawValue
        }
        onAdd(entry)
        dismiss()
    }
}
