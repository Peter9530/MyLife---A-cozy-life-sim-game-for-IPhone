import Foundation

/// Whether a room can be opened right now.
enum RoomUnlockStatus: Equatable, Sendable {
    case unlocked
    /// The player's level is too low.
    case needsLevel(Int)
    /// Every open room must be fully renovated before the next one can be opened.
    case needsRenovatedRooms
    /// Can be opened by paying `cost` coins.
    case available(cost: Int)
}

enum RepairOutcome: Equatable, Sendable {
    /// `completedRoom` is set when this repair finished the last object in a room.
    case repaired(completedRoom: RoomID?)
    /// The object isn't clean yet, is already repaired, or its room is locked.
    case notAvailable
    case cannotAfford
}

enum UnlockOutcome: Equatable, Sendable {
    case unlocked
    case notAvailable
    case cannotAfford
}

/// The renovation rules: dirty → (scrub) → clean → (pay) → repaired, and rooms
/// open one at a time once the level is reached and the open rooms are renovated.
/// Pure functions on `GameState`; `GameStore` grants the rewards they return.
extension GameState {

    func stage(of object: HouseObjectID) -> ObjectStage {
        if repairedObjects.contains(object) { return .repaired }
        if cleanedObjects.contains(object) { return .clean }
        return .dirty
    }

    func isRenovated(_ room: RoomID) -> Bool {
        completedRooms.contains(room)
    }

    func unlockStatus(for room: RoomID) -> RoomUnlockStatus {
        if unlockedRooms.contains(room) { return .unlocked }
        if level < room.unlockLevel { return .needsLevel(room.unlockLevel) }
        if !unlockedRooms.isSubset(of: completedRooms) { return .needsRenovatedRooms }
        return .available(cost: GameBalance.unlockCost(for: room))
    }

    /// The locked room that opens next (lowest unlock level).
    var nextLockedRoom: RoomID? {
        RoomID.allCases
            .filter { !unlockedRooms.contains($0) }
            .min { $0.unlockLevel < $1.unlockLevel }
    }

    /// Marks a dirty object in an open room as clean.
    /// Returns the reward to grant, or nil if nothing changed.
    mutating func clean(_ object: HouseObjectID) -> Reward? {
        guard unlockedRooms.contains(object.room), stage(of: object) == .dirty else { return nil }
        cleanedObjects.insert(object)
        return GameBalance.cleanReward(for: object)
    }

    /// Pays for and repairs a clean object. The XP reward (and room bonus) is granted by the caller.
    mutating func repair(_ object: HouseObjectID) -> RepairOutcome {
        guard unlockedRooms.contains(object.room), stage(of: object) == .clean else { return .notAvailable }
        guard spend(GameBalance.repairCost(for: object)) else { return .cannotAfford }
        repairedObjects.insert(object)

        let room = object.room
        let repaired = repairedObjects
        let roomDone = HouseObjectID.objects(in: room).allSatisfy { repaired.contains($0) }
        guard roomDone, !completedRooms.contains(room) else { return .repaired(completedRoom: nil) }
        completedRooms.insert(room)
        return .repaired(completedRoom: room)
    }

    /// Pays for and opens a locked room. The XP reward is granted by the caller.
    mutating func unlock(_ room: RoomID) -> UnlockOutcome {
        guard case .available(let cost) = unlockStatus(for: room) else { return .notAvailable }
        guard spend(cost) else { return .cannotAfford }
        unlockedRooms.insert(room)
        return .unlocked
    }
}
