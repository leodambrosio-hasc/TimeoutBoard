import SwiftData
import SwiftUI

@main
struct TimeoutBoardApp: App {
    let modelContainer: ModelContainer

    init() {
        do {
            let schema = Schema([Play.self, PracticePlan.self])
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            let container = try ModelContainer(for: schema, configurations: [config])
            StarterData.seedIfNeeded(context: container.mainContext)
            self.modelContainer = container
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
        }
        .modelContainer(modelContainer)
    }
}
