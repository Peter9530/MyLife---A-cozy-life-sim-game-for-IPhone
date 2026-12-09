import Foundation
import SwiftData

/// One saved game. The game state itself is stored as versioned JSON in `payload`,
/// which keeps SwiftData schema migrations out of the way while features are added.
@Model
final class SaveSlot {
    @Attribute(.unique) var slotID: String
    var schemaVersion: Int
    var updatedAt: Date
    var payload: Data

    init(slotID: String, schemaVersion: Int, updatedAt: Date, payload: Data) {
        self.slotID = slotID
        self.schemaVersion = schemaVersion
        self.updatedAt = updatedAt
        self.payload = payload
    }
}
