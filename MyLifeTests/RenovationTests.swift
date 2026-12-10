import Foundation
import Testing
@testable import MyLife

struct RenovationTests {

    // MARK: - Objects

    @Test func everyRoomHasObjects() {
        for room in RoomID.allCases {
            #expect(!HouseObjectID.objects(in: room).isEmpty)
        }
    }

    @Test func newGameObjectsAreDirtyAndNoRoomIsDone() {
        let state = GameState.newGame()
        for object in HouseObjectID.allCases {
            #expect(state.stage(of: object) == .dirty)
        }
        #expect(state.completedRooms.isEmpty)
    }

    @Test func cleaningGivesTheRewardOnce() {
        var state = GameState.newGame()
        let first = state.clean(.sofa)
        let second = state.clean(.sofa)
        #expect(first == GameBalance.cleanReward(for: .sofa))
        #expect(second == nil)
        #expect(state.stage(of: .sofa) == .clean)
    }

    @Test func objectsInLockedRoomsCannotBeCleaned() {
        var state = GameState.newGame()
        let reward = state.clean(.bathtub)
        #expect(reward == nil)
        #expect(state.stage(of: .bathtub) == .dirty)
    }

    @Test func repairNeedsACleanObject() {
        var state = GameState.newGame()
        let outcome = state.repair(.rug)
        #expect(outcome == .notAvailable)
        #expect(state.coins == GameBalance.startingCoins)
    }

    @Test func repairSpendsCoins() {
        var state = GameState.newGame()
        _ = state.clean(.rug)
        let outcome = state.repair(.rug)
        #expect(outcome == .repaired(completedRoom: nil))
        #expect(state.coins == GameBalance.startingCoins - GameBalance.repairCost(for: .rug))
        #expect(state.stage(of: .rug) == .repaired)
        let again = state.repair(.rug)
        #expect(again == .notAvailable)
    }

    @Test func repairWithoutEnoughCoinsChangesNothing() {
        var state = GameState.newGame()
        _ = state.clean(.sofa)
        state.coins = GameBalance.repairCost(for: .sofa) - 1
        let outcome = state.repair(.sofa)
        #expect(outcome == .cannotAfford)
        #expect(state.stage(of: .sofa) == .clean)
        #expect(state.coins == GameBalance.repairCost(for: .sofa) - 1)
    }

    @Test func repairingTheLastObjectCompletesTheRoomOnce() {
        var state = GameState.newGame()
        state.coins = 10_000
        let objects = HouseObjectID.objects(in: .kitchen)
        var completions: [RoomID] = []
        for object in objects {
            _ = state.clean(object)
            if case .repaired(let room?) = state.repair(object) {
                completions.append(room)
            }
        }
        #expect(completions == [.kitchen])
        #expect(state.isRenovated(.kitchen))
        #expect(!state.isRenovated(.livingRoom))
    }

    // MARK: - Opening rooms

    @Test func roomsOpenInOrderOnceLevelAndRenovationAllowIt() {
        var state = GameState.newGame()
        #expect(state.unlockStatus(for: .livingRoom) == .unlocked)
        #expect(state.unlockStatus(for: .bathroom) == .needsLevel(RoomID.bathroom.unlockLevel))

        state.totalXP = Progression.totalXP(toReach: RoomID.bathroom.unlockLevel)
        #expect(state.unlockStatus(for: .bathroom) == .needsRenovatedRooms)

        state.completedRooms = [.livingRoom, .kitchen]
        #expect(state.unlockStatus(for: .bathroom) == .available(cost: GameBalance.unlockCost(for: .bathroom)))
        #expect(state.nextLockedRoom == .bathroom)
    }

    @Test func unlockingSpendsCoinsAndOpensTheRoom() {
        var state = GameState.newGame()
        state.totalXP = Progression.totalXP(toReach: RoomID.bathroom.unlockLevel)
        state.completedRooms = [.livingRoom, .kitchen]
        state.coins = GameBalance.unlockCost(for: .bathroom) - 1
        let tooPoor = state.unlock(.bathroom)
        #expect(tooPoor == .cannotAfford)
        #expect(!state.unlockedRooms.contains(.bathroom))

        state.coins = GameBalance.unlockCost(for: .bathroom)
        let outcome = state.unlock(.bathroom)
        #expect(outcome == .unlocked)
        #expect(state.unlockedRooms.contains(.bathroom))
        #expect(state.coins == 0)
        #expect(state.nextLockedRoom == .bedroom)
    }

    @Test func lockedRoomsCannotBeSkipped() {
        var state = GameState.newGame()
        state.totalXP = Progression.totalXP(toReach: RoomID.garden.unlockLevel)
        state.coins = 100_000
        let outcome = state.unlock(.garden)
        #expect(outcome == .notAvailable)
    }

    // MARK: - Balance

    /// Plays the whole house with the cheapest possible luck: in every phase all repairs are paid
    /// before any room bonus arrives. Cleaning is the only coin income until jobs exist, so this
    /// fails if a balance change would leave a player stuck without coins or XP.
    @Test func fullHousePlaythroughNeverGetsStuck() {
        var state = GameState.newGame()
        state.apply(GameBalance.welcomeGift)

        let phases: [[RoomID]] = [[.livingRoom, .kitchen], [.bathroom], [.bedroom], [.garden]]
        for phase in phases {
            for room in phase where !state.unlockedRooms.contains(room) {
                // Since milestone 9 the house alone doesn't reach every room's level: the rest of the XP
                // comes from cooking, jobs and friends (see `BalanceTests`). Coins still come only from the house.
                let missingXP = Progression.totalXP(toReach: room.unlockLevel) - state.totalXP
                if missingXP > 0 { state.apply(Reward(xp: missingXP)) }
                let outcome = state.unlock(room)
                #expect(outcome == .unlocked, "could not open \(room)")
                state.apply(GameBalance.unlockReward(for: room))
            }
            let objects = phase.flatMap { HouseObjectID.objects(in: $0) }
            for object in objects {
                if let reward = state.clean(object) { state.apply(reward) }
            }
            let totalCost = objects.reduce(0) { $0 + GameBalance.repairCost(for: $1) }
            #expect(state.coins >= totalCost, "not enough coins for the repairs in \(phase)")

            var bonuses = Reward()
            for object in objects {
                let outcome = state.repair(object)
                switch outcome {
                case .repaired(let room):
                    state.apply(GameBalance.repairReward(for: object))
                    if let room { bonuses = bonuses + GameBalance.completionBonus(for: room) }
                case .notAvailable, .cannotAfford:
                    Issue.record("repair of \(object) failed: \(outcome)")
                }
            }
            state.apply(bonuses)
            for room in phase {
                #expect(state.isRenovated(room))
            }
        }
        #expect(state.completedRooms == Set(RoomID.allCases))
    }

    @Test func balanceNumbersAreSane() {
        for object in HouseObjectID.allCases {
            #expect(GameBalance.cleanReward(for: object).coins > 0)
            #expect(GameBalance.cleanReward(for: object).xp > 0)
            #expect(GameBalance.repairCost(for: object) > 0)
            #expect(GameBalance.repairReward(for: object).xp > 0)
        }
        for room in GameBalance.startingRooms {
            #expect(GameBalance.unlockCost(for: room) == 0)
        }
        #expect(GameBalance.scrubsToClean >= 1)
    }

    // MARK: - Store

    @Test @MainActor func scrubbingCleansAfterEnoughTaps() {
        let store = GameStore(saveService: nil)
        for _ in 1..<GameBalance.scrubsToClean {
            store.tapObject(.lamp, at: nil)
        }
        #expect(store.state.stage(of: .lamp) == .dirty)
        #expect(store.scrubs[.lamp] == GameBalance.scrubsToClean - 1)

        store.tapObject(.lamp, at: nil)
        #expect(store.state.stage(of: .lamp) == .clean)
        #expect(store.scrubs[.lamp] == nil)
        #expect(store.state.coins == GameBalance.startingCoins + GameBalance.cleanReward(for: .lamp).coins)
    }

    @Test @MainActor func tappingACleanObjectOffersARepair() {
        let store = GameStore(saveService: nil)
        clean(.picture, in: store)
        store.tapObject(.picture, at: nil)
        #expect(store.popup == .repair(.picture))

        let coinsBefore = store.state.coins
        store.repair(.picture)
        #expect(store.state.stage(of: .picture) == .repaired)
        #expect(store.state.coins == coinsBefore - GameBalance.repairCost(for: .picture))
        #expect(store.displayedCoins == store.state.coins)
        #expect(store.popup != .repair(.picture))
    }

    @Test @MainActor func finishingARoomCelebratesAndPaysTheBonus() {
        let store = GameStore(saveService: nil)
        let objects = HouseObjectID.objects(in: .livingRoom)
        for object in objects {
            clean(object, in: store)
        }
        for object in objects {
            store.repair(object)
        }
        #expect(store.state.isRenovated(.livingRoom))

        let cleaned = objects.reduce(Reward()) { $0 + GameBalance.cleanReward(for: $1) }
        let cost = objects.reduce(0) { $0 + GameBalance.repairCost(for: $1) }
        let expected = GameBalance.startingCoins + cleaned.coins - cost + GameBalance.completionBonus(for: .livingRoom).coins
        #expect(store.state.coins == expected)

        var seen: [PopupKind] = []
        while let popup = store.popup {
            seen.append(popup)
            store.dismissPopup()
        }
        #expect(seen.contains(.roomComplete(.livingRoom)))
    }

    @Test @MainActor func nextGoalWalksThroughTheRoom() {
        let store = GameStore(saveService: nil)
        store.claimWelcomeGift(from: nil)
        store.choosePet(.cat)
        #expect(store.nextGoal.icon == "bubbles.and.sparkles.fill")
        for object in HouseObjectID.objects(in: .livingRoom) {
            clean(object, in: store)
        }
        #expect(store.nextGoal.icon == "hammer.fill")
    }

    @Test @MainActor func lockedRoomTapExplainsWhy() {
        let store = GameStore(saveService: nil)
        store.tapLockedRoom(.bathroom, at: nil)
        #expect(store.popup == nil)
        #expect(store.toast != nil)
    }

    @Test @MainActor func snapshotReflectsRoomsAndObjects() {
        let store = GameStore(saveService: nil)
        let snapshot = store.houseSnapshot
        #expect(snapshot.rooms[.livingRoom] == .open(renovated: false))
        #expect(snapshot.rooms[.bathroom] == .locked(level: RoomID.bathroom.unlockLevel))
        #expect(snapshot.objects[.sofa] == .dirty)
        #expect(snapshot.objects.count == HouseObjectID.allCases.count)
    }

    @MainActor private func clean(_ object: HouseObjectID, in store: GameStore) {
        for _ in 0..<GameBalance.scrubsToClean {
            store.tapObject(object, at: nil)
        }
    }
}
