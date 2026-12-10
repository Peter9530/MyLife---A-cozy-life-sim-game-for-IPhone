import Foundation
import Testing
@testable import MyLife

struct FriendTests {

    private func state(level: Int, coins: Int = 1_000) -> GameState {
        var state = GameState.newGame()
        state.totalXP = Progression.totalXP(toReach: level)
        state.coins = coins
        return state
    }

    // MARK: - Friends

    @Test func friendsBecomeAvailableByLevel() {
        let beginner = state(level: 1)
        for friend in FriendID.allCases {
            #expect(beginner.friendStatus(friend) == .needsLevel(friend.unlockLevel))
        }
        let veteran = state(level: 20)
        for friend in FriendID.allCases {
            #expect(veteran.friendStatus(friend) == .available)
        }
        let levels = FriendID.allCases.map { $0.unlockLevel }
        #expect(levels.min() == GameBalance.friendsUnlockLevel)
        #expect(levels == levels.sorted())
    }

    @Test func everyFriendHasAUniqueGiftThatTheShopDoesNotSell() {
        let gifts = FriendID.allCases.map { $0.gift }
        #expect(Set(gifts).count == gifts.count)
        #expect(DecorID.shopItems.count + gifts.count == DecorID.allCases.count)
        for friend in FriendID.allCases {
            #expect(!DecorID.shopItems.contains(friend.gift))
            #expect(friend.gift.giftFrom == friend)
            #expect(!friend.room.isOutdoor)
            #expect(friend.homeDecor.contains(friend.gift), "\(friend) doesn't show their own gift")
        }
    }

    @Test func giftDecorationsCannotBeBought() {
        var state = state(level: 30, coins: 100_000)
        state.unlockedRooms = Set(RoomID.allCases)
        #expect(state.decorStatus(.gramophone) == .giftOnly(.sofie))
        let reward = state.buyDecor(.gramophone)
        #expect(reward == nil)
        #expect(!state.ownedDecor.contains(.gramophone))
    }

    // MARK: - Once a day

    @Test func choresHappenOnceADay() {
        var state = state(level: 5)
        let first = state.doChore(for: .sofie, today: 100)
        #expect(first?.reward == GameBalance.choreReward(friendLevel: 0))
        #expect(state.progress(with: .sofie).hearts == 1)

        let again = state.doChore(for: .sofie, today: 100)
        #expect(again == nil)
        #expect(state.progress(with: .sofie).hearts == 1)

        #expect(state.canDoChore(for: .sofie, today: 101))
        let tomorrow = state.doChore(for: .sofie, today: 101)
        #expect(tomorrow != nil)
        #expect(state.progress(with: .sofie).hearts == 2)
    }

    @Test func lockedFriendsCannotBeVisited() {
        var state = state(level: 5)
        let chore = state.doChore(for: .nora, today: 1)
        #expect(chore == nil)
        state.ingredients[.milk] = 3
        let gift = state.giveGift(to: .nora, today: 1)
        #expect(gift == nil)
        #expect(state.friends.isEmpty)
        #expect(state.count(of: .milk) == 3)
    }

    @Test func aGiftUsesTheirFavouriteIngredient() {
        var state = state(level: 5)
        let nothing = state.giveGift(to: .sofie, today: 1)
        #expect(nothing == nil)

        state.ingredients[.honey] = 2
        let given = state.giveGift(to: .sofie, today: 1)
        #expect(given?.reward == GameBalance.friendGiftReward)
        #expect(state.count(of: .honey) == 1)

        let twice = state.giveGift(to: .sofie, today: 1)
        #expect(twice == nil)
        #expect(state.count(of: .honey) == 1)

        // Helping out is a separate thing to do the same day.
        let chore = state.doChore(for: .sofie, today: 1)
        #expect(chore != nil)
        #expect(state.progress(with: .sofie).hearts == 2)
    }

    // MARK: - Friendship levels

    @Test func aNewLevelBringsAThankYouGift() {
        var state = state(level: 5)
        state.friends[.sofie] = FriendProgress(hearts: GameBalance.friendLevelThresholds[0] - 1)
        let outcome = state.doChore(for: .sofie, today: 1)
        #expect(outcome?.newLevel == 1)
        #expect(outcome?.reward == GameBalance.choreReward(friendLevel: 0) + GameBalance.friendLevelGift(level: 1))
        #expect(outcome?.giftedDecor == nil)
    }

    @Test func bestFriendsGiveTheirUniqueDecoration() {
        var state = state(level: 5)
        var levels: [Int] = []
        var decorations: [DecorID] = []
        var day = 0
        while state.friendLevel(.sofie) < GameBalance.maxFriendLevel && day < 100 {
            day += 1
            if let outcome = state.doChore(for: .sofie, today: day) {
                if let level = outcome.newLevel { levels.append(level) }
                if let decor = outcome.giftedDecor { decorations.append(decor) }
            }
        }
        #expect(levels == Array(1...GameBalance.maxFriendLevel))
        #expect(decorations == [.gramophone])
        #expect(day == GameBalance.friendLevelThresholds.last)
        #expect(state.decorStatus(.gramophone) == .owned)
    }

    @Test func friendLevelsFollowTheThresholds() {
        #expect(GameBalance.friendLevel(hearts: 0) == 0)
        #expect(GameBalance.heartsToNextFriendLevel(hearts: 0) == GameBalance.friendLevelThresholds[0])
        let top = GameBalance.friendLevelThresholds.last ?? 0
        #expect(GameBalance.friendLevel(hearts: top) == GameBalance.maxFriendLevel)
        #expect(GameBalance.heartsToNextFriendLevel(hearts: top) == nil)
        #expect(GameBalance.friendLevelThresholds == GameBalance.friendLevelThresholds.sorted())
    }

    @Test func daysChangeAtMidnight() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Copenhagen"))
        let morning = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 2, hour: 8)))
        let evening = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 2, hour: 23, minute: 50)))
        let nextDay = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 3, hour: 0, minute: 5)))
        let today = GameDay.number(for: morning, calendar: calendar)
        #expect(GameDay.number(for: evening, calendar: calendar) == today)
        #expect(GameDay.number(for: nextDay, calendar: calendar) == today + 1)
    }

    // MARK: - Store

    @MainActor
    private func storeAtLevel(_ level: Int) -> GameStore {
        let store = GameStore(saveService: nil)
        store.grant(Reward(xp: Progression.totalXP(toReach: level)), from: nil)
        while store.popup != nil {
            store.dismissPopup()
        }
        return store
    }

    @Test @MainActor func theFriendsPlaceOpensTheFriendsList() {
        let beginner = GameStore(saveService: nil)
        beginner.enterPlace(.friends)
        #expect(beginner.popup == nil)

        let store = storeAtLevel(GameBalance.friendsUnlockLevel)
        store.enterPlace(.friends)
        #expect(store.popup == .friendsList)

        store.visitFriend(.nora)
        #expect(store.visitingFriend == nil)

        store.visitFriend(.sofie)
        #expect(store.visitingFriend == .sofie)
        #expect(store.popup == nil)

        store.leaveFriend()
        #expect(store.visitingFriend == nil)
    }

    @Test @MainActor func helpingAndGivingThroughTheStore() {
        let store = storeAtLevel(5)
        var now = Date(timeIntervalSinceReferenceDate: 800_000_000)
        store.now = { now }
        let coins = store.state.coins
        let pay = GameBalance.choreReward(friendLevel: 0).coins

        store.finishChore(for: .sofie, from: nil)
        #expect(store.state.progress(with: .sofie).hearts == 1)
        #expect(store.state.coins == coins + pay)

        store.finishChore(for: .sofie, from: nil)
        #expect(store.state.progress(with: .sofie).hearts == 1)

        // No honey in the pantry: one is bought on the way.
        store.giveFriendGift(.sofie, from: nil)
        #expect(store.state.progress(with: .sofie).hearts == 2)
        #expect(store.state.coins == coins + pay - GameBalance.price(of: .honey))
        #expect(store.state.count(of: .honey) == 0)

        now = now.addingTimeInterval(86_400)
        store.finishChore(for: .sofie, from: nil)
        #expect(store.state.progress(with: .sofie).hearts == 3)
        #expect(store.state.friendLevel(.sofie) == 1)
    }
}
