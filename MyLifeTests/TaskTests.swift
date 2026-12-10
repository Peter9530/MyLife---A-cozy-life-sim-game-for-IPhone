import Foundation
import Testing
@testable import MyLife

struct TaskTests {

    private func state(level: Int, coins: Int = 1_000) -> GameState {
        var state = GameState.newGame()
        state.totalXP = Progression.totalXP(toReach: level)
        state.coins = coins
        return state
    }

    /// A player with everything open: renovated house, pets, kitchen, jobs and friends.
    private func veteran() -> GameState {
        var state = state(level: 20)
        state.unlockedRooms = Set(RoomID.allCases)
        state.cleanedObjects = Set(HouseObjectID.allCases)
        state.repairedObjects = Set(HouseObjectID.allCases)
        state.completedRooms = Set(RoomID.allCases)
        state.pets = [.cat]
        return state
    }

    // MARK: - Daily tasks

    @Test func aNewGameGetsTasksItCanDo() {
        var state = GameState.newGame()
        var generator = SeededGenerator(seed: 1)
        let drew = state.refreshDailyTasks(today: 10, using: &generator)
        #expect(drew)
        let kinds = state.todaysTasks(today: 10).map { $0.kind }
        #expect(Set(kinds) == [.clean, .repair, .drive])
        let clean = state.todaysTasks(today: 10).first { $0.kind == .clean }
        #expect(clean?.target == GameBalance.dailyTaskTarget(.clean))
    }

    @Test func tasksAreDrawnOnceADay() {
        var state = veteran()
        var generator = SeededGenerator(seed: 2)
        state.refreshDailyTasks(today: 5, using: &generator)
        let first = state.dailyTasks
        let again = state.refreshDailyTasks(today: 5, using: &generator)
        #expect(!again)
        #expect(state.dailyTasks == first)

        let tomorrow = state.refreshDailyTasks(today: 6, using: &generator)
        #expect(tomorrow)
        #expect(state.dailyTasks?.day == 6)
        #expect(state.todaysTasks(today: 6).count == GameBalance.dailyTaskCount)
        #expect(state.todaysTasks(today: 5).isEmpty)
    }

    @Test func tasksOnlyAskForWhatIsOpen() {
        let veteran = veteran()
        let available = Set(veteran.availableDailyTaskKinds)
        // Nothing left to clean or repair in a finished house.
        #expect(!available.contains(.clean))
        #expect(!available.contains(.repair))
        #expect(available.contains(.workShift))
        #expect(available.contains(.helpFriend))
        #expect(available.contains(.petPets))

        for seed in UInt64(1)...30 {
            var state = veteran
            var generator = SeededGenerator(seed: seed)
            state.refreshDailyTasks(today: 1, using: &generator)
            let kinds = state.todaysTasks(today: 1).map { $0.kind }
            #expect(Set(kinds).count == kinds.count)
            #expect(Set(kinds).isSubset(of: available))
        }
    }

    @Test func cleaningTasksNeverAskForMoreThanIsDirty() {
        var state = GameState.newGame()
        let objects = HouseObjectID.allCases.filter { state.unlockedRooms.contains($0.room) }
        state.cleanedObjects = Set(objects.dropFirst())
        var generator = SeededGenerator(seed: 3)
        state.refreshDailyTasks(today: 1, using: &generator)
        let clean = state.todaysTasks(today: 1).first { $0.kind == .clean }
        #expect(clean?.target == 1)
    }

    @Test func progressAndClaiming() {
        var state = GameState.newGame()
        var generator = SeededGenerator(seed: 4)
        state.refreshDailyTasks(today: 1, using: &generator)
        let target = GameBalance.dailyTaskTarget(.clean)

        let early = state.claimDailyTask(.clean, today: 1)
        #expect(early == nil)
        for _ in 0..<target {
            state.recordTask(.clean, today: 1)
        }
        let extra = state.recordTask(.clean, today: 1)
        #expect(!extra)
        let unrelated = state.recordTask(.workShift, today: 1)
        #expect(!unrelated)
        #expect(state.hasClaimableTasks(today: 1))

        let reward = state.claimDailyTask(.clean, today: 1)
        #expect(reward == GameBalance.dailyTaskReward(level: state.level))
        let twice = state.claimDailyTask(.clean, today: 1)
        #expect(twice == nil)
        #expect(!state.hasClaimableTasks(today: 1))
    }

    @Test func yesterdaysTasksNoLongerCount() {
        var state = GameState.newGame()
        var generator = SeededGenerator(seed: 5)
        state.refreshDailyTasks(today: 1, using: &generator)
        let moved = state.recordTask(.drive, today: 2)
        #expect(!moved)
        state.recordTask(.drive, today: 1)
        #expect(!state.hasClaimableTasks(today: 2))
        let late = state.claimDailyTask(.drive, today: 2)
        #expect(late == nil)
    }

    @Test func theChestOpensWhenEveryTaskIsClaimed() {
        var state = veteran()
        var generator = SeededGenerator(seed: 6)
        state.refreshDailyTasks(today: 1, using: &generator)
        let tasks = state.todaysTasks(today: 1)
        #expect(!state.canOpenDailyChest(today: 1))

        for task in tasks {
            state.recordTask(task.kind, today: 1, count: task.target)
            _ = state.claimDailyTask(task.kind, today: 1)
        }
        #expect(state.canOpenDailyChest(today: 1))
        let flour = state.count(of: .flour)
        let chest = state.openDailyChest(today: 1)
        #expect(chest == GameBalance.dailyChestReward(level: state.level))
        #expect(state.count(of: .flour) == flour + (GameBalance.dailyChestIngredients[.flour] ?? 0))
        #expect(state.dailyChestIsOpen(today: 1))
        let again = state.openDailyChest(today: 1)
        #expect(again == nil)
    }

    @Test func taskRewardsGrowWithTheLevel() {
        for kind in DailyTaskKind.allCases {
            #expect(GameBalance.dailyTaskTarget(kind) >= 1)
        }
        #expect(GameBalance.dailyTaskReward(level: 10).coins > GameBalance.dailyTaskReward(level: 2).coins)
        #expect(GameBalance.dailyChestReward(level: 10).xp > GameBalance.dailyChestReward(level: 2).xp)
    }

    // MARK: - Long-term goals

    @Test func goalsCountWhatTheSaveAlreadyHolds() {
        var state = GameState.newGame()
        state.completedRooms = [.livingRoom]
        #expect(state.achievementCount(.renovateRooms) == 1)
        #expect(state.canClaimAchievement(.renovateRooms))

        let first = state.claimAchievement(.renovateRooms)
        #expect(first == GameBalance.achievementReward(step: 1))
        #expect(state.claimedSteps(.renovateRooms) == 1)
        #expect(state.nextAchievementTarget(.renovateRooms) == GameBalance.achievementSteps(.renovateRooms)[1])
        #expect(!state.canClaimAchievement(.renovateRooms))
        let early = state.claimAchievement(.renovateRooms)
        #expect(early == nil)
    }

    @Test func everyGoalHasRisingSteps() {
        for achievement in Achievement.allCases {
            let steps = GameBalance.achievementSteps(achievement)
            #expect(!steps.isEmpty)
            #expect(steps == steps.sorted(), "\(achievement)")
            #expect(Set(steps).count == steps.count, "\(achievement)")
        }
        #expect(GameBalance.achievementReward(step: 2).coins > GameBalance.achievementReward(step: 1).coins)
        // Goals the game can't reach would sit there forever.
        #expect(GameBalance.achievementSteps(.renovateRooms).last == RoomID.allCases.count)
        #expect(GameBalance.achievementSteps(.bestFriends).last == FriendID.allCases.count)
        #expect(GameBalance.achievementSteps(.bestGuestFriends).last == GuestID.allCases.count)
        #expect(GameBalance.achievementSteps(.carPaints).last == CarPaint.allCases.count)
        #expect((GameBalance.achievementSteps(.decorate).last ?? 0) <= DecorID.allCases.count)
        let maxPets = GameBalance.petCapacity(unlockedRooms: Set(RoomID.allCases))
        #expect((GameBalance.achievementSteps(.pets).last ?? 0) <= maxPets)
    }

    @Test func aFinishedGoalCanNoLongerBeClaimed() {
        var state = GameState.newGame()
        state.completedRooms = Set(RoomID.allCases)
        var claimed = 0
        while state.claimAchievement(.renovateRooms) != nil {
            claimed += 1
        }
        #expect(claimed == GameBalance.achievementSteps(.renovateRooms).count)
        #expect(state.nextAchievementTarget(.renovateRooms) == nil)
    }

    @Test func dishesAreCounted() {
        var state = veteran()
        let before = state.dishesCooked
        let oatmeal = state.cook(.oatmeal, stars: 2)
        #expect(oatmeal != nil)
        #expect(state.dishesCooked == before + 1)
        #expect(state.achievementCount(.cookDishes) == before + 1)
    }

    // MARK: - Store

    @Test @MainActor func theTasksButtonOpensTheList() {
        let store = GameStore(saveService: nil)
        store.openTasks()
        #expect(store.popup == .tasks)
        #expect(!store.state.todaysTasks(today: store.today).isEmpty)
    }

    @Test @MainActor func doingThingsCountsAndClaimingPays() {
        let store = GameStore(saveService: nil)
        store.now = { Date(timeIntervalSinceReferenceDate: 900_000_000) }
        store.refreshDailyTasks()
        #expect(store.state.dailyTasks?.day == store.today)

        // A new game always gets the drive task (cleaning and repairing are the only others it can do).
        store.enterPlace(.home)
        let drive = store.state.todaysTasks(today: store.today).first { $0.kind == .drive }
        #expect(drive?.isDone == true)
        #expect(store.hasClaimableTasks)

        let coins = store.state.coins
        store.claimDailyTask(.drive, from: nil)
        #expect(store.state.coins == coins + GameBalance.dailyTaskReward(level: store.state.level).coins)
    }

    @Test @MainActor func scrubbingCountsTowardsTheCleaningTask() {
        let store = GameStore(saveService: nil)
        let object = HouseObjectID.allCases.first { store.state.unlockedRooms.contains($0.room) } ?? .sofa
        for _ in 0..<GameBalance.scrubsToClean {
            store.tapObject(object, at: nil)
        }
        let clean = store.state.todaysTasks(today: store.today).first { $0.kind == .clean }
        #expect(clean?.progress == 1)
    }

    @Test @MainActor func aNewDayBringsNewTasks() {
        let store = GameStore(saveService: nil)
        var now = Date(timeIntervalSinceReferenceDate: 900_000_000)
        store.now = { now }
        store.refreshDailyTasks()
        let today = store.today
        now = now.addingTimeInterval(86_400)
        store.refreshDailyTasks()
        #expect(store.today == today + 1)
        #expect(store.state.dailyTasks?.day == today + 1)
    }
}
