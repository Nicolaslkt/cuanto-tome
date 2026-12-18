import SwiftUI
import SwiftData

@main
struct CuantoTomeApp: App {
    init() {
        Theme.setUp()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
        .modelContainer(for: DrinkEntry.self)
    }
}
