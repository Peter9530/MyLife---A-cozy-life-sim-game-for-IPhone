import Foundation
import Testing
@testable import MyLife

struct CookingTests {

    /// A game where the stove is repaired, with plenty of coins.
    private func kitchenState(coins: Int = 500, level: Int = 1) -> GameState {
        var state = GameState.newGame()
        state.cleanedObjects.insert(.stove)
        state.repairedObjects.insert(.stove)
        state.coins = coins
        state.totalXP = Progression.totalXP(toReach: level)
        return state
    }

    // MARK: - Mini-game

    @Test func timingMarkerBouncesBackAndForth() {
        #expect(CookingTiming.position(elapsed: 0, period: 2) == 0)
        #expect(abs(CookingTiming.position(elapsed: 0.5, period: 2) - 0.5) < 1e-9)
        #expect(abs(CookingTiming.position(elapsed: 1, period: 2) - 1) < 1e-9)
        #expect(abs(CookingTiming.position(elapsed: 1.5, period: 2) - 0.5) < 1e-9)
        #expect(abs(CookingTiming.position(elapsed: 2, period: 2)) < 1e-9)
        #expect(CookingTiming.position(elapsed: 5, period: 0) == 0)
    }

    @Test func gradesDependOnDistanceFromTheMiddle() {
        #expect(CookingTiming.grade(position: 0.5) == .perfect)
        #expect(CookingTiming.grade(position: 0.5 + GameBalance.perfectZone / 2) == .perfect)
        #expect(CookingTiming.grade(position: 0.5 - (GameBalance.perfectZone + GameBalance.goodZone) / 2) == .good)
        #expect(CookingTiming.grade(position: 0) == .miss)
        #expect(CookingTiming.grade(position: 1) == .miss)
    }

    @Test func starsFollowThePoints() {
        #expect(GameBalance.stars(for: [.perfect, .perfect]) == 3)
        #expect(GameBalance.stars(for: [.perfect, .good]) == 2)
        #expect(GameBalance.stars(for: [.perfect, .miss]) == 2)
        #expect(GameBalance.stars(for: [.good, .miss]) == 1)
        #expect(GameBalance.stars(for: [.miss]) == 1)
        #expect(GameBalance.stars(for: []) == 2)
    }

    @Test func everyRecipeHasSteps() {
        for recipe in RecipeID.allCases {
            #expect(!recipe.steps.isEmpty)
            #expect(recipe.steps.contains { $0.isTiming })
        }
    }

    // MARK: - Recipes & ingredients

    @Test func nothingCanBeCookedBeforeTheStoveIsRepaired() {
        var state = GameState.newGame()
        #expect(!state.kitchenIsOpen)
        #expect(state.cookStatus(for: .oatmeal) == .needsStove)
        let bought = state.buy(.flour)
        #expect(!bought)
        #expect(state.coins == GameBalance.startingCoins)
    }

    @Test func recipeStatusShowsWhatIsMissing() {
        let state = kitchenState()
        #expect(state.cookStatus(for: .oatmeal) == .ready)
        #expect(state.cookStatus(for: .pancakes) == .missing([.flour: 1, .egg: 1, .milk: 1]))
        #expect(state.cookStatus(for: .layerCake) == .locked(level: GameBalance.recipe(.layerCake).level))
        #expect(state.priceOfMissing(for: .pancakes) == GameBalance.ingredientCost(of: .pancakes))
    }

    @Test func buyingIngredientsSpendsCoins() {
        var state = kitchenState(coins: 100)
        let bought = state.buy(.cheese, count: 2)
        #expect(bought)
        #expect(state.count(of: .cheese) == 2)
        #expect(state.coins == 100 - 2 * GameBalance.price(of: .cheese))
    }

    @Test func buyingWithoutEnoughCoinsChangesNothing() {
        var state = kitchenState(coins: GameBalance.ingredientCost(of: .pancakes) - 1)
        let before = state
        let bought = state.buyMissing(for: .pancakes)
        #expect(!bought)
        #expect(state == before)
    }

    @Test func buyMissingOnlyBuysWhatIsNeeded() {
        var state = kitchenState(coins: 100)
        state.ingredients[.flour] = 3
        let bought = state.buyMissing(for: .pancakes)
        #expect(bought)
        #expect(state.count(of: .flour) == 3)
        #expect(state.count(of: .egg) == 1)
        #expect(state.count(of: .milk) == 1)
        #expect(state.coins == 100 - GameBalance.price(of: .egg) - GameBalance.price(of: .milk))
        #expect(state.cookStatus(for: .pancakes) == .ready)
    }

    @Test func cookingUsesTheIngredientsAndPays() {
        var state = kitchenState()
        state.ingredients = [.flour: 2, .egg: 1, .milk: 1]
        let reward = state.cook(.pancakes, stars: 3)
        #expect(reward == GameBalance.dishReward(.pancakes, stars: 3))
        #expect(state.ingredients == [.flour: 1])
        #expect(state.flags.contains(.cookedFirstDish))

        let again = state.cook(.pancakes, stars: 3)
        #expect(again == nil)
        #expect(state.ingredients == [.flour: 1])
    }

    @Test func moreStarsPayMore() {
        for recipe in RecipeID.allCases {
            let one = GameBalance.dishReward(recipe, stars: 1)
            let two = GameBalance.dishReward(recipe, stars: 2)
            let three = GameBalance.dishReward(recipe, stars: 3)
            #expect(one.coins < two.coins && two.coins < three.coins)
            #expect(one.xp <= two.xp && two.xp <= three.xp)
        }
    }

    /// Even a one-star dish earns more than its ingredients cost, and the free recipe means
    /// the player can always earn coins once the stove works.
    @Test func cookingIsAlwaysWorthIt() {
        for recipe in RecipeID.allCases {
            #expect(GameBalance.dishReward(recipe, stars: 1).coins > GameBalance.ingredientCost(of: recipe))
            #expect(GameBalance.recipe(recipe).level <= GameBalance.maxLevel)
        }
        #expect(GameBalance.recipe(.oatmeal).ingredients.isEmpty)
        #expect(GameBalance.recipe(.oatmeal).level == 1)
        #expect(GameBalance.dishReward(.oatmeal, stars: 1).coins > 0)
    }

    // MARK: - Decorations

    @Test func decorationsNeedTheirRoomAndLevel() {
        let fresh = kitchenState()
        #expect(fresh.decorStatus(.towels) == .needsRoom(.bathroom))
        #expect(fresh.decorStatus(.plant) == .needsLevel(GameBalance.decorLevel(.plant)))

        let grown = kitchenState(level: 4)
        #expect(grown.decorStatus(.plant) == .available(cost: GameBalance.decorPrice(.plant)))
        #expect(grown.decorStatus(.cakeStand) == .available(cost: GameBalance.decorPrice(.cakeStand)))
    }

    @Test func buyingADecorationSpendsCoinsOnce() {
        var state = kitchenState(coins: 300, level: 4)
        let reward = state.buyDecor(.plant)
        #expect(reward == Reward(xp: GameBalance.decorXP(.plant)))
        #expect(state.ownedDecor == [.plant])
        #expect(state.coins == 300 - GameBalance.decorPrice(.plant))
        #expect(state.decorStatus(.plant) == .owned)

        let again = state.buyDecor(.plant)
        #expect(again == nil)
        #expect(state.coins == 300 - GameBalance.decorPrice(.plant))
    }

    @Test func decorationsCannotBeBoughtWithoutEnoughCoins() {
        var state = kitchenState(coins: GameBalance.decorPrice(.clock) - 1, level: 4)
        let reward = state.buyDecor(.clock)
        #expect(reward == nil)
        #expect(state.ownedDecor.isEmpty)
    }

    @Test func everyDecorationCanEventuallyBeBought() {
        var state = kitchenState(coins: 10_000, level: GameBalance.maxLevel)
        state.unlockedRooms = Set(RoomID.allCases)
        for decor in DecorID.shopItems {
            let reward = state.buyDecor(decor)
            #expect(reward != nil, "\(decor) could not be bought")
        }
        #expect(state.ownedDecor == Set(DecorID.shopItems))
    }

    // MARK: - Store

    @Test @MainActor func theShopWaitsForTheStove() {
        let store = GameStore(saveService: nil)
        store.openShop()
        #expect(store.popup == nil)
        #expect(store.toast != nil)

        repairStove(in: store)
        store.openShop()
        #expect(store.popup == .shop)
    }

    @Test @MainActor func cookingRoundTrip() {
        let store = GameStore(saveService: nil)
        repairStove(in: store)

        store.tapObject(.stove, at: nil)
        #expect(store.popup == .kitchen)

        store.startCooking(.oatmeal)
        #expect(store.popup == .cooking(.oatmeal))
        store.cancelCooking()
        #expect(store.popup == .kitchen)

        store.startCooking(.oatmeal)
        store.finishCooking(.oatmeal, grades: [.perfect])
        #expect(store.popup == .dishReady(.oatmeal, stars: 3))

        let coinsBefore = store.state.coins
        store.sellDish(.oatmeal, stars: 3, from: nil)
        #expect(store.state.coins == coinsBefore + GameBalance.dishReward(.oatmeal, stars: 3).coins)
        #expect(store.state.flags.contains(.cookedFirstDish))
        #expect(store.popup != .dishReady(.oatmeal, stars: 3))
    }

    @Test @MainActor func lockedOrMissingRecipesDoNotStart() {
        let store = GameStore(saveService: nil)
        repairStove(in: store)
        store.openKitchen()
        store.startCooking(.pancakes)
        #expect(store.popup == .kitchen)
        store.startCooking(.layerCake)
        #expect(store.popup == .kitchen)
    }

    @Test @MainActor func buyAndCookBuysTheMissingIngredients() {
        let store = GameStore(saveService: nil)
        repairStove(in: store)
        store.openKitchen()
        let coinsBefore = store.state.coins
        store.buyMissingAndCook(.pancakes)
        #expect(store.popup == .cooking(.pancakes))
        #expect(store.state.coins == coinsBefore - GameBalance.ingredientCost(of: .pancakes))
        #expect(store.displayedCoins == store.state.coins)
        #expect(store.state.cookStatus(for: .pancakes) == .ready)
    }

    @Test @MainActor func buyingADecorationPutsItInTheHouse() {
        let store = GameStore(saveService: nil)
        repairStove(in: store)
        store.grant(Reward(coins: 500, xp: Progression.totalXP(toReach: 4)), from: nil)
        drainPopups(store)

        store.openShop()
        store.buyDecor(.plant, from: nil)
        #expect(store.state.ownedDecor.contains(.plant))
        #expect(store.houseSnapshot.decor.contains(.plant))
        #expect(store.toast != nil)
    }

    @Test @MainActor func theNextGoalAsksForAMealOnce() {
        let store = GameStore(saveService: nil)
        store.claimWelcomeGift(from: nil)
        store.choosePet(.dog)
        repairStove(in: store)
        #expect(store.nextGoal.icon == "frying.pan.fill")
        #expect(store.houseSnapshot.kitchenIsOpen)

        store.startCooking(.oatmeal)
        store.finishCooking(.oatmeal, grades: [.good])
        store.sellDish(.oatmeal, stars: 2, from: nil)
        #expect(store.nextGoal.icon != "frying.pan.fill")
    }

    // MARK: - Helpers

    @MainActor private func repairStove(in store: GameStore) {
        for _ in 0..<GameBalance.scrubsToClean {
            store.tapObject(.stove, at: nil)
        }
        store.repair(.stove)
        drainPopups(store)
        #expect(store.state.kitchenIsOpen)
    }

    @MainActor private func drainPopups(_ store: GameStore) {
        var guardCount = 0
        while store.popup != nil && guardCount < 20 {
            store.dismissPopup()
            guardCount += 1
        }
    }
}
