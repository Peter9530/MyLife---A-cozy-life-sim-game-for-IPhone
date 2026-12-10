import Foundation
import Testing
@testable import MyLife

struct FarmTests {
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func state(level: Int, coins: Int) -> GameState {
        var state = GameState.newGame()
        state.totalXP = Progression.totalXP(toReach: level)
        state.coins = coins
        return state
    }

    /// A player who has just bought the farm, with coins to spare.
    private func farmer(coins: Int = 100_000) -> GameState {
        var state = state(level: GameBalance.farmUnlockLevel, coins: coins + GameBalance.farmPrice)
        _ = state.buyFarm()
        return state
    }

    // MARK: - Buying

    @Test func theFarmIsForSaleFromItsLevel() {
        var early = state(level: GameBalance.farmUnlockLevel - 1, coins: 1_000_000)
        #expect(early.farmStatus == .needsLevel(GameBalance.farmUnlockLevel))
        let tooEarly = early.buyFarm()
        #expect(tooEarly == nil)

        var poor = state(level: GameBalance.farmUnlockLevel, coins: 100)
        #expect(poor.farmStatus == .available(cost: GameBalance.farmPrice))
        let tooPoor = poor.buyFarm()
        #expect(tooPoor == nil)
        #expect(poor.farm == nil)
        #expect(poor.coins == 100)

        var buyer = state(level: GameBalance.farmUnlockLevel, coins: GameBalance.farmPrice)
        let reward = buyer.buyFarm()
        #expect(reward == GameBalance.farmPurchaseReward)
        #expect(buyer.coins == 0)
        #expect(buyer.farmStatus == .owned)
        #expect(buyer.farm?.fields.count == GameBalance.farmStartFields)
        #expect(Set(buyer.farm?.animals.keys.map { $0 } ?? []) == Set(GameBalance.farmStartAnimals))
    }

    @Test func nothingHappensWithoutAFarm() {
        var state = state(level: 30, coins: 100_000)
        let planted = state.plant(.wheat, in: 0, now: start)
        #expect(!planted)
        let harvest = state.harvest(0, now: start)
        #expect(harvest == nil)
        let fed = state.feed(.hens, now: start)
        #expect(!fed)
        let field = state.buyField()
        #expect(!field)
        #expect(state.coins == 100_000)
    }

    // MARK: - Fields

    @Test func cropsGrowInRealTime() {
        var state = farmer()
        let coins = state.coins
        let wheat = GameBalance.crop(.wheat)
        let planted = state.plant(.wheat, in: 0, now: start)
        #expect(planted)
        #expect(state.coins == coins - wheat.seedCost)
        #expect(state.plotStage(0, now: start) == .growing(.wheat, remaining: wheat.growTime, progress: 0))

        let halfway = start.addingTimeInterval(wheat.growTime / 2)
        #expect(state.plotStage(0, now: halfway) == .growing(.wheat, remaining: wheat.growTime / 2, progress: 0.5))
        let early = state.harvest(0, now: halfway)
        #expect(early == nil)

        let ripe = start.addingTimeInterval(wheat.growTime)
        #expect(state.plotStage(0, now: ripe) == .ready(.wheat))
        let harvest = state.harvest(0, now: ripe)
        #expect(harvest == FarmHarvest(ingredient: .flour, amount: wheat.yield, reward: Reward(xp: wheat.xp)))
        #expect(state.count(of: .flour) == wheat.yield)
        #expect(state.plotStage(0, now: ripe) == .empty)
        #expect(state.farm?.harvests == 1)
    }

    @Test func aFieldHoldsOneCropAtATime() {
        var state = farmer()
        _ = state.plant(.apple, in: 1, now: start)
        let coins = state.coins
        let again = state.plant(.wheat, in: 1, now: start)
        #expect(!again)
        let outside = state.plant(.wheat, in: 99, now: start)
        #expect(!outside)
        #expect(state.coins == coins)
    }

    @Test func aClockSetBackDoesNotBreakAField() {
        var state = farmer()
        _ = state.plant(.potato, in: 0, now: start)
        let total = GameBalance.crop(.potato).growTime
        #expect(state.plotStage(0, now: start.addingTimeInterval(-3_600)) == .growing(.potato, remaining: total, progress: 0))
    }

    @Test func fieldsCanBeBoughtUpToTheMaximum() {
        var state = farmer(coins: 1_000_000)
        var prices: [Int] = []
        while let price = state.nextFieldPrice {
            prices.append(price)
            let bought = state.buyField()
            #expect(bought)
        }
        #expect(state.farm?.fields.count == GameBalance.farmMaxFields)
        #expect(prices == prices.sorted())
        #expect(prices.count == GameBalance.farmMaxFields - GameBalance.farmStartFields)
        let more = state.buyField()
        #expect(!more)
    }

    // MARK: - Animals

    @Test func animalsAreFedThenCollectedFrom() {
        var state = farmer()
        let hens = GameBalance.animal(.hens)
        #expect(state.penStage(.hens, now: start) == .hungry)
        let nothing = state.collect(.hens, now: start)
        #expect(nothing == nil)

        let fed = state.feed(.hens, now: start)
        #expect(fed)
        let early = state.collect(.hens, now: start.addingTimeInterval(hens.time / 2))
        #expect(early == nil)

        let done = start.addingTimeInterval(hens.time)
        #expect(state.penStage(.hens, now: done) == .ready)
        let eggs = state.collect(.hens, now: done)
        #expect(eggs?.ingredient == .egg)
        #expect(state.count(of: .egg) == hens.yield)
        #expect(state.penStage(.hens, now: done) == .hungry)
    }

    @Test func moreAnimalsCanBeBought() {
        var state = farmer()
        #expect(state.penStage(.cow, now: start) == .notOwned)
        let unfed = state.feed(.cow, now: start)
        #expect(!unfed)

        let coins = state.coins
        let bought = state.buyAnimal(.cow)
        #expect(bought)
        #expect(state.coins == coins - GameBalance.animal(.cow).price)
        #expect(state.penStage(.cow, now: start) == .hungry)
        let twice = state.buyAnimal(.cow)
        #expect(!twice)
    }

    // MARK: - Selling & balance

    @Test func sellingUsesTheMarketPrice() {
        var state = farmer()
        state.ingredients[.apple] = 10
        let reward = state.sellAll(.apple)
        #expect(reward == Reward(coins: 10 * GameBalance.sellPrice(of: .apple)))
        #expect(state.count(of: .apple) == 0)
        let again = state.sellAll(.apple)
        #expect(again == nil)
        // Buying to sell never earns anything.
        for ingredient in IngredientID.allCases {
            #expect(GameBalance.sellPrice(of: ingredient) <= GameBalance.price(of: ingredient))
        }
    }

    @Test func everyCropAndAnimalTurnsAProfit() {
        var lastProfit = 0
        let crops = CropID.allCases.sorted { GameBalance.crop($0).growTime < GameBalance.crop($1).growTime }
        for crop in crops {
            let economy = GameBalance.crop(crop)
            let profit = economy.yield * GameBalance.sellPrice(of: crop.product) - economy.seedCost
            #expect(profit > 0, "\(crop)")
            // Longer waits pay more per harvest.
            #expect(profit > lastProfit, "\(crop)")
            lastProfit = profit
        }
        for animal in FarmAnimal.allCases {
            let economy = GameBalance.animal(animal)
            #expect(economy.yield * GameBalance.sellPrice(of: animal.product) > economy.feedCost, "\(animal)")
        }
        for animal in GameBalance.farmStartAnimals {
            #expect(GameBalance.animal(animal).price == 0)
        }
    }

    @Test func clockText() {
        #expect(FarmClock.text(42) == "42 s")
        #expect(FarmClock.text(15 * 60) == "15 min")
        #expect(FarmClock.text(4 * 3_600) == "4 t")
    }

    // MARK: - Store

    @MainActor
    private func storeAtFarmLevel() -> GameStore {
        let store = GameStore(saveService: nil)
        store.grant(Reward(coins: GameBalance.farmPrice + 5_000, xp: Progression.totalXP(toReach: GameBalance.farmUnlockLevel)), from: nil)
        while store.popup != nil {
            store.dismissPopup()
        }
        return store
    }

    @Test @MainActor func drivingToTheFarmOffersItThenOpensIt() {
        let store = storeAtFarmLevel()
        store.enterPlace(.farm)
        #expect(store.popup == .buyFarm)

        store.buyFarm(from: nil)
        #expect(store.state.farm != nil)
        #expect(store.showsFarm)

        store.closeFarm()
        #expect(!store.showsFarm)
        while store.popup != nil {
            store.dismissPopup()
        }
        store.enterPlace(.farm)
        #expect(store.showsFarm)
        #expect(store.popup == nil)
    }

    @Test @MainActor func sowingAndHarvestingThroughTheStore() {
        let store = storeAtFarmLevel()
        store.buyFarm(from: nil)
        var now = Date(timeIntervalSinceReferenceDate: 800_000_000)
        store.now = { now }

        store.plant(.tomato, in: 0)
        #expect(store.state.plotStage(0, now: now) != .empty)
        now = now.addingTimeInterval(GameBalance.crop(.tomato).growTime)
        store.harvest(0, from: nil)
        #expect(store.state.count(of: .tomato) == GameBalance.crop(.tomato).yield)
        #expect(store.state.farm?.harvests == 1)

        let coins = store.state.coins
        store.sellAll(.tomato, from: nil)
        #expect(store.state.coins == coins + GameBalance.crop(.tomato).yield * GameBalance.sellPrice(of: .tomato))
    }
}
