import Foundation
import Testing
@testable import MyLife

struct EconomyTests {

    @Test func newGameStartsWithStartingCoinsAndRooms() {
        let state = GameState.newGame()
        #expect(state.coins == GameBalance.startingCoins)
        #expect(state.totalXP == 0)
        #expect(state.unlockedRooms == GameBalance.startingRooms)
        #expect(state.flags.isEmpty)
    }

    @Test func applyingRewardAddsCoinsAndXP() {
        var state = GameState.newGame()
        let result = state.apply(Reward(coins: 40, xp: 5))
        #expect(state.coins == GameBalance.startingCoins + 40)
        #expect(state.totalXP == 5)
        #expect(!result.didLevelUp)
    }

    @Test func negativeRewardsAreIgnored() {
        var state = GameState.newGame()
        state.apply(Reward(coins: -500, xp: -50))
        #expect(state.coins == GameBalance.startingCoins)
        #expect(state.totalXP == 0)
    }

    @Test func rewardReportsLevelUps() {
        var state = GameState.newGame()
        let result = state.apply(Reward(xp: Progression.totalXP(toReach: 3)))
        #expect(result.previousLevel == 1)
        #expect(result.newLevel == 3)
        #expect(result.didLevelUp)
    }

    @Test func coinsAreCapped() {
        var state = GameState.newGame()
        state.apply(Reward(coins: GameBalance.maxCoins))
        state.apply(Reward(coins: 1_000))
        #expect(state.coins == GameBalance.maxCoins)
    }

    @Test func spendingWithinBudgetSucceeds() {
        var state = GameState.newGame()
        let spent = state.spend(100)
        #expect(spent)
        #expect(state.coins == GameBalance.startingCoins - 100)
    }

    @Test func spendingMoreThanYouHaveFailsAndChangesNothing() {
        var state = GameState.newGame()
        let spent = state.spend(GameBalance.startingCoins + 1)
        #expect(!spent)
        #expect(state.coins == GameBalance.startingCoins)
    }

    @Test func negativePricesAreRejected() {
        var state = GameState.newGame()
        #expect(!state.canAfford(-10))
        let spent = state.spend(-10)
        #expect(!spent)
        #expect(state.coins == GameBalance.startingCoins)
    }

    @Test func welcomeGiftReachesLevelTwo() {
        var state = GameState.newGame()
        let result = state.apply(GameBalance.welcomeGift)
        #expect(result.newLevel == 2)
    }

    @Test @MainActor func welcomeGiftCanOnlyBeClaimedOnce() {
        let store = GameStore(saveService: nil)
        store.claimWelcomeGift(from: nil)
        let coinsAfterFirst = store.state.coins
        store.claimWelcomeGift(from: nil)
        #expect(store.state.flags.contains(.welcomeGiftClaimed))
        #expect(coinsAfterFirst == GameBalance.startingCoins + GameBalance.welcomeGift.coins)
        #expect(store.state.coins == coinsAfterFirst)
        #expect(store.popup == .levelUp(level: 2))
        #expect(store.displayedCoins == store.state.coins)
    }

    @Test @MainActor func storeSpendFailsGracefully() {
        let store = GameStore(saveService: nil)
        #expect(!store.spend(GameBalance.startingCoins * 10))
        #expect(store.state.coins == GameBalance.startingCoins)
        #expect(store.toast != nil)
    }
}
