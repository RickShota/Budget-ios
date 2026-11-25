import SwiftUI

@main
struct MyApp: App {
    @State private var store = BudgetStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .tint(.blue)
        }
    }
}
