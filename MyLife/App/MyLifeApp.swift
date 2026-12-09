import SwiftData
import SwiftUI

@main
struct MyLifeApp: App {
    private let container: ModelContainer
    @State private var store: GameStore

    init() {
        let container = PersistenceController.makeContainer()
        self.container = container
        let saveService = SaveService(context: container.mainContext)
        _store = State(initialValue: GameStore(saveService: saveService, feedback: LiveFeedback()))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
        }
        .modelContainer(container)
    }
}
