import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \DrinkEntry.date, order: .reverse) private var entries: [DrinkEntry]

    @State private var showingAdd = false

    private struct DayGroup: Identifiable {
        let day: Date
        let items: [DrinkEntry]
        var id: Date { day }
    }

    private var groupedByDay: [DayGroup] {
        let cal = Calendar.current
        let groups = Dictionary(grouping: entries) { cal.startOfDay(for: $0.date) }
        return groups.keys.sorted(by: >).map { DayGroup(day: $0, items: groups[$0] ?? []) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    ContentUnavailableView(
                        "Todavía no hay nada",
                        systemImage: "mug",
                        description: Text("Sumá tu primera cerveza o fernet desde la pestaña Contar.")
                    )
                } else {
                    List {
                        ForEach(groupedByDay) { group in
                            Section {
                                ForEach(group.items) { entry in
                                    HStack {
                                        Text(entry.type.emoji)
                                        Text(entry.cantidad > 1 ? "\(entry.cantidad) × \(entry.descripcion)" : entry.descripcion)
                                        Spacer()
                                        Text(entry.date.formatted(date: .omitted, time: .shortened))
                                            .foregroundStyle(Theme.sub)
                                    }
                                }
                                .onDelete { offsets in
                                    for i in offsets { context.delete(group.items[i]) }
                                }
                            } header: {
                                SectionTitle(group.day.formatted(date: .complete, time: .omitted))
                            }
                            .listRowBackground(Theme.card)
                        }
                    }
                }
            }
            .gameBackground()
            .navigationTitle("Historial")
            .toolbar {
                Button {
                    showingAdd = true
                } label: {
                    Label("Agregar", systemImage: "plus")
                }
            }
            .sheet(isPresented: $showingAdd) {
                AddEntryView(mode: .manual)
            }
        }
    }
}
