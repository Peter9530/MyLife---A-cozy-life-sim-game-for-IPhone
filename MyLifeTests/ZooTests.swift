import Foundation
import Testing
@testable import MyLife

struct ZooTests {
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let hour: TimeInterval = 3_600

    private func state(level: Int, coins: Int) -> GameState {
        var state = GameState.newGame()
        state.totalXP = Progression.totalXP(toReach: level)
        state.coins = coins
        return state
    }

    /// A player who has just bought the zoo (at `start`), with coins to spare.
    private func zookeeper(level: Int = GameBalance.zooUnlockLevel, coins: Int = 100_000) -> GameState {
        var state = state(level: level, coins: coins + GameBalance.zooPrice)
        _ = state.buyZoo(now: start)
        return state
    }

    private var penguinRate: Double { Double(GameBalance.zooAnimal(.penguins).coinsPerHour) }

    // MARK: - Buying

    @Test func theZooIsForSaleFromItsLevel() {
        var early = state(level: GameBalance.zooUnlockLevel - 1, coins: 10_000_000)
        #expect(early.zooStatus == .needsLevel(GameBalance.zooUnlockLevel))
        let tooEarly = early.buyZoo(now: start)
        #expect(tooEarly == nil)

        var poor = state(level: GameBalance.zooUnlockLevel, coins: 100)
        #expect(poor.zooStatus == .available(cost: GameBalance.zooPrice))
        let tooPoor = poor.buyZoo(now: start)
        #expect(tooPoor == nil)
        #expect(poor.zoo == nil)
        #expect(poor.coins == 100)

        var buyer = state(level: GameBalance.zooUnlockLevel, coins: GameBalance.zooPrice)
        let reward = buyer.buyZoo(now: start)
        #expect(reward == GameBalance.zooPurchaseReward)
        #expect(buyer.coins == 0)
        #expect(buyer.zooStatus == .owned)
        #expect(Set(buyer.zoo?.enclosures.keys.map { $0 } ?? []) == Set(GameBalance.zooStartAnimals))
        for animal in GameBalance.zooStartAnimals {
            #expect(GameBalance.zooAnimal(animal).price == 0)
            #expect(GameBalance.zooAnimal(animal).level <= GameBalance.zooUnlockLevel)
        }
    }

    @Test func nothingHappensWithoutAZoo() {
        var state = state(level: 60, coins: 1_000_000)
        #expect(state.zooCash(now: start.addingTimeInterval(5 * hour)) == 0)
        let cash = state.collectZooCash(now: start)
        #expect(cash == nil)
        let fed = state.feedZooAnimal(.penguins, now: start)
        #expect(fed == nil)
        let bought = state.buyZooAnimal(.monkeys, now: start)
        #expect(!bought)
        #expect(state.coins == 1_000_000)
    }

    // MARK: - Tickets

    @Test func happyAnimalsDrawAllTheirVisitors() {
        var state = zookeeper()
        let fed = state.feedZooAnimal(.penguins, now: start)
        #expect(fed == Reward(xp: GameBalance.zooAnimal(.penguins).xp))
        #expect(state.zooCash(now: start.addingTimeInterval(2 * hour)) == Int(2 * penguinRate))

        let coins = state.coins
        let cash = state.collectZooCash(now: start.addingTimeInterval(2 * hour))
        #expect(cash == Reward(coins: Int(2 * penguinRate)))
        // The reward is paid by the store (with coins flying to the HUD).
        #expect(state.coins == coins)
        #expect(state.zooCash(now: start.addingTimeInterval(2 * hour)) == 0)
        #expect(state.zoo?.ticketCoins == Int(2 * penguinRate))
        let again = state.collectZooCash(now: start.addingTimeInterval(2 * hour))
        #expect(again == nil)
    }

    @Test func hungryAnimalsDrawHalf() {
        let state = zookeeper()
        #expect(state.zooAnimalStage(.penguins, now: start) == .hungry)
        #expect(state.zooCash(now: start.addingTimeInterval(2 * hour)) == Int(2 * penguinRate * GameBalance.zooHungryShare))
    }

    @Test func happinessWearsOff() {
        var state = zookeeper()
        _ = state.feedZooAnimal(.penguins, now: start)
        let happy = GameBalance.zooHappyTime
        #expect(state.zooAnimalStage(.penguins, now: start.addingTimeInterval(happy / 2)) == .happy(remaining: happy / 2, progress: 0.5))
        #expect(state.zooAnimalStage(.penguins, now: start.addingTimeInterval(happy)) == .hungry)
        // Fed once, then left: happy hours count in full, the rest at half.
        let later = start.addingTimeInterval(happy + 2 * hour)
        let expected = penguinRate * (happy / hour) + penguinRate * GameBalance.zooHungryShare * 2
        #expect(state.zooCash(now: later) == Int(expected))

        let coins = state.coins
        let twice = state.feedZooAnimal(.penguins, now: start.addingTimeInterval(happy / 2))
        #expect(twice == nil)
        #expect(state.coins == coins)
        let again = state.feedZooAnimal(.penguins, now: later)
        #expect(again != nil)
        #expect(state.coins == coins - GameBalance.zooAnimal(.penguins).feedCost)
    }

    @Test func theCashBoxFillsUp() {
        let state = zookeeper()
        let cap = GameBalance.zooCashCap
        #expect(state.zooCashFill(now: start.addingTimeInterval(cap / 2)) == 0.5)
        #expect(state.zooCashFill(now: start.addingTimeInterval(cap * 3)) == 1)
        // A week away pays no more than a full cash box.
        let full = state.zooCash(now: start.addingTimeInterval(cap))
        #expect(state.zooCash(now: start.addingTimeInterval(7 * 24 * hour)) == full)
        #expect(full == Int(penguinRate * GameBalance.zooHungryShare * cap / hour))
    }

    @Test func aClockSetBackNeverPaysTwice() {
        var state = zookeeper()
        _ = state.collectZooCash(now: start.addingTimeInterval(4 * hour))
        #expect(state.zooCash(now: start.addingTimeInterval(2 * hour)) == 0)
        let early = state.collectZooCash(now: start.addingTimeInterval(2 * hour))
        #expect(early == nil)
        // Back to the right time: only what came after the last emptying.
        #expect(state.zooCash(now: start.addingTimeInterval(4 * hour)) == 0)
        _ = state.feedZooAnimal(.penguins, now: start.addingTimeInterval(-hour))
        #expect(state.zooAnimalStage(.penguins, now: start.addingTimeInterval(-2 * hour)) == .happy(remaining: GameBalance.zooHappyTime, progress: 1))
    }

    // MARK: - Animals

    @Test func animalsComeWithTheLevels() {
        let levels = ZooAnimalID.allCases.map { GameBalance.zooAnimal($0).level }
        #expect(levels == levels.sorted())
        let prices = ZooAnimalID.allCases.map { GameBalance.zooAnimal($0).price }
        #expect(prices == prices.sorted())

        var state = zookeeper()
        let monkeys = GameBalance.zooAnimal(.monkeys)
        #expect(state.zooAnimalStage(.monkeys, now: start) == .needsLevel(monkeys.level))
        let early = state.buyZooAnimal(.monkeys, now: start)
        #expect(!early)

        state.totalXP = Progression.totalXP(toReach: monkeys.level)
        #expect(state.zooAnimalStage(.monkeys, now: start) == .forSale(price: monkeys.price))
        let coins = state.coins
        let bought = state.buyZooAnimal(.monkeys, now: start)
        #expect(bought)
        #expect(state.coins == coins - monkeys.price)
        #expect(state.zooAnimalStage(.monkeys, now: start) == .hungry)
        let twice = state.buyZooAnimal(.monkeys, now: start)
        #expect(!twice)
        // A new animal's visitors start paying when it arrives, not before.
        #expect(state.zooCash(now: start) == 0)
    }

    @Test func everyAnimalComesBeforeTheLastLevel() {
        for animal in ZooAnimalID.allCases {
            let economy = GameBalance.zooAnimal(animal)
            #expect(economy.level >= GameBalance.zooUnlockLevel && economy.level <= GameBalance.maxLevel, "\(animal)")
            #expect(economy.coinsPerHour > 0 && economy.feedCost > 0 && economy.xp > 0, "\(animal)")
        }
    }

    @Test func zooTasksAndGoals() {
        var state = zookeeper()
        #expect(state.availableDailyTaskKinds.contains(.feedZooAnimals))
        #expect(state.achievementCount(.zooAnimals) == 1)
        #expect(!GameState.newGame().availableDailyTaskKinds.contains(.feedZooAnimals))
        state.totalXP = Progression.totalXP(toReach: GameBalance.maxLevel)
        for animal in ZooAnimalID.allCases {
            _ = state.buyZooAnimal(animal, now: start)
        }
        #expect(state.achievementCount(.zooAnimals) == ZooAnimalID.allCases.count)
        #expect(GameBalance.achievementSteps(.zooAnimals).last == ZooAnimalID.allCases.count)
    }

    // MARK: - Store

    @MainActor
    private func storeAtZooLevel() -> GameStore {
        let store = GameStore(saveService: nil)
        store.grant(Reward(coins: GameBalance.zooPrice + 5_000, xp: Progression.totalXP(toReach: GameBalance.zooUnlockLevel)), from: nil)
        while store.popup != nil {
            store.dismissPopup()
        }
        return store
    }

    @Test @MainActor func drivingToTheZooOffersItThenOpensIt() {
        let store = storeAtZooLevel()
        store.enterPlace(.zoo)
        #expect(store.popup == .buyZoo)

        store.buyZoo(from: nil)
        #expect(store.state.zoo != nil)
        #expect(store.showsZoo)

        store.closeZoo()
        #expect(!store.showsZoo)
        while store.popup != nil {
            store.dismissPopup()
        }
        store.enterPlace(.zoo)
        #expect(store.showsZoo)
        #expect(store.popup == nil)
    }

    @Test @MainActor func feedingAndEmptyingTheCashBoxThroughTheStore() {
        let store = storeAtZooLevel()
        var now = Date(timeIntervalSinceReferenceDate: 800_000_000)
        store.now = { now }
        store.buyZoo(from: nil)

        store.feedZooAnimal(.penguins, from: nil)
        #expect(store.state.zooAnimalStage(.penguins, now: now) != .hungry)
        now = now.addingTimeInterval(3 * 3_600)
        let coins = store.state.coins
        let cash = store.state.zooCash(now: now)
        #expect(cash > 0)
        store.collectZooCash(from: nil)
        #expect(store.state.coins == coins + cash)
    }
}
