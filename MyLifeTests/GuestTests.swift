import Foundation
import Testing
@testable import MyLife

/// Deterministic random numbers (SplitMix64), so guest arrivals can be tested.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

struct GuestTests {

    private func kitchenState(level: Int = 1, coins: Int = 500) -> GameState {
        var state = GameState.newGame()
        state.cleanedObjects.insert(.stove)
        state.repairedObjects.insert(.stove)
        state.coins = coins
        state.totalXP = Progression.totalXP(toReach: level)
        return state
    }

    // MARK: - Arrivals

    @Test func noGuestsBeforeTheStoveWorks() {
        var state = GameState.newGame()
        var generator = SeededGenerator(seed: 1)
        let arrived = state.inviteGuests(using: &generator)
        #expect(arrived.isEmpty)
        #expect(state.guests.isEmpty)
    }

    @Test func moreGuestsFitAsTheLevelRises() {
        for (level, expected) in [(1, 1), (4, 2), (7, 3), (GameBalance.maxLevel, 3)] {
            var state = kitchenState(level: level)
            var generator = SeededGenerator(seed: UInt64(level))
            state.inviteGuests(using: &generator)
            #expect(state.guests.count == expected, "level \(level)")
            #expect(Set(state.guests.map(\.guest)).count == state.guests.count)
        }
    }

    @Test func guestsOnlyWishForDishesThePlayerCanCook() {
        for seed in UInt64(0)..<40 {
            var state = kitchenState(level: 1)
            var generator = SeededGenerator(seed: seed)
            state.inviteGuests(using: &generator)
            #expect(state.guests.allSatisfy { $0.wish == .pancakes })

            var grown = kitchenState(level: 5)
            grown.inviteGuests(using: &generator)
            for visit in grown.guests {
                #expect(visit.wish != .oatmeal)
                #expect(GameBalance.recipe(visit.wish).level <= 5)
            }
        }
    }

    @Test func theGuestWhoJustLeftIsNotNext() {
        for seed in UInt64(0)..<40 {
            var state = kitchenState(level: 1)
            var generator = SeededGenerator(seed: seed)
            state.inviteGuests(excluding: .anna, using: &generator)
            #expect(state.guests.first?.guest != .anna)
        }
    }

    @Test func aFullQueueInvitesNobody() {
        var state = kitchenState(level: 4)
        var generator = SeededGenerator(seed: 7)
        state.inviteGuests(using: &generator)
        let queue = state.guests
        let more = state.inviteGuests(using: &generator)
        #expect(more.isEmpty)
        #expect(state.guests == queue)
    }

    // MARK: - Serving

    @Test func servingPaysTheBonusAndUsesTheIngredients() {
        var state = kitchenState()
        state.guests = [GuestVisit(guest: .mads, wish: .pancakes)]
        state.ingredients = [.flour: 1, .egg: 1, .milk: 1]
        let outcome = state.serve(.mads, stars: 2)
        #expect(outcome == ServeOutcome(reward: GameBalance.guestReward(.pancakes, stars: 2), newFriendshipLevel: nil))
        #expect(state.guests.isEmpty)
        #expect(state.ingredients.isEmpty)
        #expect(state.serves(of: .mads) == 1)
        #expect(state.flags.contains(.cookedFirstDish))
    }

    @Test func reachingAFriendshipLevelBringsAGift() {
        var state = kitchenState()
        state.friendship[.anna] = GameBalance.friendshipThresholds[0] - 1
        state.guests = [GuestVisit(guest: .anna, wish: .oatmeal)]
        let outcome = state.serve(.anna, stars: 3)
        let expected = GameBalance.guestReward(.oatmeal, stars: 3) + GameBalance.friendshipGift(level: 1)
        #expect(outcome == ServeOutcome(reward: expected, newFriendshipLevel: 1))
        #expect(state.friendshipLevel(of: .anna) == 1)
        #expect(state.ingredients == GameBalance.friendshipGiftIngredients(for: .anna))
    }

    @Test func servingNeedsTheGuestAndTheIngredients() {
        var state = kitchenState()
        state.guests = [GuestVisit(guest: .ida, wish: .pancakes)]
        let missing = state.serve(.ida, stars: 2)
        #expect(missing == nil)
        #expect(state.guests.count == 1)
        #expect(state.friendship.isEmpty)

        let absent = state.serve(.karl, stars: 2)
        #expect(absent == nil)
    }

    @Test func guestsPayMoreThanTheMarket() {
        for recipe in RecipeID.allCases {
            for stars in 1...3 {
                let guest = GameBalance.guestReward(recipe, stars: stars)
                let market = GameBalance.dishReward(recipe, stars: stars)
                #expect(guest.coins > market.coins)
                #expect(guest.xp >= market.xp)
            }
        }
    }

    @Test func friendshipLevelsFollowTheThresholds() {
        #expect(GameBalance.friendshipLevel(serves: 0) == 0)
        #expect(GameBalance.friendshipLevel(serves: GameBalance.friendshipThresholds[0]) == 1)
        #expect(GameBalance.friendshipLevel(serves: 1_000) == GameBalance.maxFriendshipLevel)
        #expect(GameBalance.servesToNextFriendshipLevel(serves: 0) == GameBalance.friendshipThresholds[0])
        #expect(GameBalance.servesToNextFriendshipLevel(serves: 1_000) == nil)
        #expect(GameBalance.friendshipThresholds == GameBalance.friendshipThresholds.sorted())
    }

    @Test func everyGuestHasAFavouriteAndAGift() {
        #expect(Set(GuestID.allCases.map(\.favorite)).count == GuestID.allCases.count)
        for guest in GuestID.allCases {
            #expect(guest.favorite != .oatmeal)
            #expect(!GameBalance.friendshipGiftIngredients(for: guest).isEmpty)
        }
    }

    @Test func levelUpsAnnounceNewGuestSpots() {
        #expect(GameBalance.unlocks(atLevel: 4).contains { $0.icon == "person.2.fill" })
        #expect(GameBalance.unlocks(atLevel: 7).contains { $0.icon == "person.2.fill" })
        #expect(!GameBalance.unlocks(atLevel: 5).contains { $0.icon == "person.2.fill" })
    }

    // MARK: - Store

    @Test @MainActor func aGuestArrivesWhenTheStoveIsRepaired() {
        let store = GameStore(saveService: nil)
        #expect(store.state.guests.isEmpty)
        repairStove(in: store)
        #expect(store.state.guests.count == GameBalance.guestSlots(level: store.state.level))
        #expect(store.houseSnapshot.guests == store.state.guests)
    }

    @Test @MainActor func servingAGuestFromTheirWish() {
        let store = GameStore(saveService: nil)
        repairStove(in: store)
        guard let visit = store.state.guests.first else {
            Issue.record("No guest arrived")
            return
        }

        store.handle(.tappedGuest(visit.guest))
        #expect(store.popup == .guest(visit.guest))

        store.cookForGuest(visit.guest)
        #expect(store.popup == .cooking(visit.wish))
        store.finishCooking(visit.wish, grades: [.perfect, .perfect, .perfect])
        #expect(store.popup == .dishReady(visit.wish, stars: 3))

        let coinsBefore = store.state.coins
        store.serveGuest(visit.guest, stars: 3, from: nil)
        #expect(store.state.coins >= coinsBefore + GameBalance.guestReward(visit.wish, stars: 3).coins)
        #expect(store.state.serves(of: visit.guest) == 1)
        #expect(store.state.visit(of: visit.guest) == nil)
        #expect(store.state.guests.count == GameBalance.guestSlots(level: store.state.level))
        #expect(store.popup != .dishReady(visit.wish, stars: 3))
    }

    @Test @MainActor func theNextGoalPointsAtTheFirstGuest() {
        let store = GameStore(saveService: nil)
        store.claimWelcomeGift(from: nil)
        store.choosePet(.cat)
        repairStove(in: store)
        store.startCooking(.oatmeal)
        store.finishCooking(.oatmeal, grades: [.good])
        store.sellDish(.oatmeal, stars: 2, from: nil)
        #expect(store.nextGoal.icon == "person.fill")

        guard let visit = store.state.guests.first else {
            Issue.record("No guest arrived")
            return
        }
        store.cookForGuest(visit.guest)
        store.finishCooking(visit.wish, grades: [.good])
        store.serveGuest(visit.guest, stars: 2, from: nil)
        #expect(store.nextGoal.icon != "person.fill")
    }

    @MainActor private func repairStove(in store: GameStore) {
        for _ in 0..<GameBalance.scrubsToClean {
            store.tapObject(.stove, at: nil)
        }
        store.repair(.stove)
        var guardCount = 0
        while store.popup != nil && guardCount < 20 {
            store.dismissPopup()
            guardCount += 1
        }
    }
}
