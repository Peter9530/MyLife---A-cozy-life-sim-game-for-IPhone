import Foundation
import SwiftData

enum PersistenceController {

    /// Creates the app's SwiftData container. Never crashes: if the on-disk store
    /// can't be opened, the game falls back to an in-memory store for this session.
    @MainActor
    static func makeContainer(inMemory: Bool = false) -> ModelContainer {
        let schema = Schema([SaveSlot.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            // An in-memory store with a single simple model cannot realistically fail.
            return try! ModelContainer(for: schema, configurations: [memory])
        }
    }
}

/// Reads and writes the player's `GameState` through SwiftData.
@MainActor
final class SaveService {
    static let mainSlotID = "main"

    private let context: ModelContext
    private let encoder: JSONEncoder
    private let decoder = JSONDecoder()

    init(context: ModelContext) {
        self.context = context
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        self.encoder = encoder
    }

    /// Returns the saved game, or nil if there is none (or it can't be read).
    func load() -> GameState? {
        guard let slot = fetchSlot(id: Self.mainSlotID) else { return nil }
        do {
            let state = try decoder.decode(GameState.self, from: slot.payload)
            return GameState.migrated(state)
        } catch {
            backUpUnreadable(slot)
            return nil
        }
    }

    @discardableResult
    func save(_ state: GameState) -> Bool {
        do {
            let data = try encoder.encode(state)
            if let slot = fetchSlot(id: Self.mainSlotID) {
                slot.payload = data
                slot.schemaVersion = state.version
                slot.updatedAt = .now
            } else {
                context.insert(SaveSlot(slotID: Self.mainSlotID, schemaVersion: state.version, updatedAt: .now, payload: data))
            }
            try context.save()
            return true
        } catch {
            return false
        }
    }

    func deleteAll() {
        try? context.delete(model: SaveSlot.self)
        try? context.save()
    }

    private func fetchSlot(id: String) -> SaveSlot? {
        var descriptor = FetchDescriptor<SaveSlot>(predicate: #Predicate { $0.slotID == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// Keeps a copy of a save we couldn't decode, so a bad update never silently destroys progress.
    private func backUpUnreadable(_ slot: SaveSlot) {
        let backupID = "backup-\(Int(Date.now.timeIntervalSince1970))"
        guard fetchSlot(id: backupID) == nil else { return }
        context.insert(SaveSlot(slotID: backupID, schemaVersion: slot.schemaVersion, updatedAt: .now, payload: slot.payload))
        try? context.save()
    }
}
