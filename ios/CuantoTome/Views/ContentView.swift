import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            CounterView()
                .tabItem { Label("Contar", systemImage: "plus.circle.fill") }
            HistoryView()
                .tabItem { Label("Historial", systemImage: "list.bullet") }
            StatsView()
                .tabItem { Label("Estadísticas", systemImage: "chart.bar.fill") }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: DrinkEntry.self, inMemory: true)
}
