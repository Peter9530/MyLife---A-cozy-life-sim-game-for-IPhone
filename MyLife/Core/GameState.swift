import Foundation

/// The complete, Codable snapshot of a player's game.
///
/// Saved as JSON inside a SwiftData `SaveSlot`. Every field is decoded with a
/// default, so saves from older versions keep loading when new fields are added.
struct GameState: Codable, Equatable, Sendable {
    static let currentVersion = 1

    var version: Int
    var coins: Int
    var totalXP: Int
    var unlockedRooms: Set<RoomID>
    var flags: Set<GameFlag>
    var settings: GameSettings
    var createdAt: Date
    var lastPlayedAt: Date
}

extension GameState {

    static func newGame(now: Date = .now) -> GameState {
        GameState(
            version: currentVersion,
            coins: GameBalance.startingCoins,
            totalXP: 0,
            unlockedRooms: GameBalance.startingRooms,
            flags: [],
            settings: GameSettings(),
            createdAt: now,
            lastPlayedAt: now
        )
    }

    /// Upgrades an older save to the current format.
    static func migrated(_ state: GameState) -> GameState {
        var state = state
        // Future migrations go here, keyed on `state.version`.
        state.version = currentVersion
        return state
    }

    init(from decoder: Decoder) throws {
        let fresh = GameState.newGame()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 1
        coins = try container.decodeIfPresent(Int.self, forKey: .coins) ?? fresh.coins
        totalXP = try container.decodeIfPresent(Int.self, forKey: .totalXP) ?? fresh.totalXP
        // Decode as raw strings so unknown values from newer builds are skipped instead of failing.
        if let rawRooms = try container.decodeIfPresent([String].self, forKey: .unlockedRooms) {
            unlockedRooms = Set(rawRooms.compactMap(RoomID.init(rawValue:)))
        } else {
            unlockedRooms = fresh.unlockedRooms
        }
        if let rawFlags = try container.decodeIfPresent([String].self, forKey: .flags) {
            flags = Set(rawFlags.compactMap(GameFlag.init(rawValue:)))
        } else {
            flags = fresh.flags
        }
        settings = try container.decodeIfPresent(GameSettings.self, forKey: .settings) ?? fresh.settings
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? fresh.createdAt
        lastPlayedAt = try container.decodeIfPresent(Date.self, forKey: .lastPlayedAt) ?? fresh.lastPlayedAt
    }
}

/// One-off story beats and tutorial steps the player has completed.
enum GameFlag: String, Codable, Sendable {
    case welcomeGiftClaimed
}

struct GameSettings: Codable, Equatable, Sendable {
    var soundOn = true
    var musicOn = true
    var hapticsOn = true
}

extension GameSettings {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        soundOn = try container.decodeIfPresent(Bool.self, forKey: .soundOn) ?? true
        musicOn = try container.decodeIfPresent(Bool.self, forKey: .musicOn) ?? true
        hapticsOn = try container.decodeIfPresent(Bool.self, forKey: .hapticsOn) ?? true
    }
}
