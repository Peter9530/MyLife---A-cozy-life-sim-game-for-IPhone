import Testing
@testable import MyLife

/// Plays the game with a simple, typical player to check the pacing (milestone 9).
/// See `Hukommelse/balance.md` for the targets these bounds come from.
struct BalanceTests {

    @Test func aTypicalPlayerNeverGetsStuckAndFollowsThePlannedPace() {
        let sim = BalanceSimulation()
        sim.play(untilLevel: 25, maxDays: 150)

        let level5 = sim.hoursAt[5] ?? 99
        let level15 = sim.hoursAt[15] ?? 99
        let level25 = sim.hoursAt[25] ?? 99
        let houseDone = sim.houseDoneHours ?? 99
        let coinsAt25 = sim.coinsAt25 ?? 0
        print("Balance: level 5 after \(level5) h, house done after \(houseDone) h, level 15 after \(level15) h, "
              + "level 25 after \(level25) h on day \(sim.dayAt25 ?? 0) with \(coinsAt25) coins")

        #expect(!sim.gotStuck)
        #expect(sim.state.level >= 25)
        // Friends open in the first session.
        #expect(level5 <= 0.5)
        // The whole house takes an evening or two, not weeks.
        #expect(houseDone <= 1.5)
        #expect(level15 >= 0.6 && level15 <= 3)
        #expect(level25 >= 4 && level25 <= 12)
        // The farm is about affordable when it unlocks: not free, not out of reach.
        #expect(coinsAt25 >= GameBalance.farmPrice / 2)
        #expect(coinsAt25 <= GameBalance.farmPrice * 3)
    }

    @Test func theHouseAloneDoesNotReachTheGarden() {
        // Every XP the house gives before the garden: welcome gift, cleaning, repairs, room bonuses and openings.
        var xp = GameBalance.welcomeGift.xp
        for object in HouseObjectID.allCases where object.room != .garden {
            xp += GameBalance.cleanReward(for: object).xp + GameBalance.repairReward(for: object).xp
        }
        for room in RoomID.allCases where room != .garden {
            xp += GameBalance.completionBonus(for: room).xp + GameBalance.unlockReward(for: room).xp
        }
        let level = Progression.level(forTotalXP: xp)
        // Cooking, jobs or friends are needed for the garden…
        #expect(level < RoomID.garden.unlockLevel)
        // …but the house is still the main road through the first levels.
        #expect(level >= RoomID.bathroom.unlockLevel)
    }

    @Test func jobsAndGuestsPayAboutTheSamePerMinute() {
        // Rough real-time guesses: a shift (with driving) 150 s, a dish 40 s.
        let shift = GameBalance.shiftBonus(.nails, jobLevel: 1)
            + GameBalance.customerPay(.nails, jobLevel: 1, stars: 2)
            + GameBalance.customerPay(.nails, jobLevel: 1, stars: 2)
            + GameBalance.customerPay(.nails, jobLevel: 1, stars: 2)
        let guest = GameBalance.guestReward(.pancakes, stars: 2)
        let shiftXPPerMinute = Double(shift.xp) / 2.5
        let guestXPPerMinute = Double(guest.xp) / (40.0 / 60.0)
        let ratio = shiftXPPerMinute / guestXPPerMinute
        #expect(ratio >= 0.6 && ratio <= 1.6)
    }

    @Test func dailyRewardsAreABonusNotTheMainIncome() {
        for level in [5, 15, 30] {
            let tasks = GameBalance.dailyTaskReward(level: level).coins * GameBalance.dailyTaskCount
            let daily = tasks + GameBalance.dailyChestReward(level: level).coins
            // About 20 minutes of shifts at job level 1 earns more than a day's tasks.
            let shift = GameBalance.shiftBonus(.nails, jobLevel: 1).coins
                + 3 * GameBalance.customerPay(.nails, jobLevel: 1, stars: 2).coins
            #expect(daily < shift * 8, "level \(level)")
            #expect(daily > 0)
        }
    }
}

/// A player who renovates whenever they can, otherwise serves guests and works shifts (2 stars on average),
/// visits every friend once a day and collects the daily tasks and goals.
/// Rough real-time guesses: 8 s per cleaned or repaired object, 40 s per dish, 150 s per shift (with driving),
/// 30 s per friend visit, 25 minutes of play a day.
final class BalanceSimulation {
    private(set) var state = GameState.newGame()
    private var generator = SeededGenerator(seed: 2026)
    private(set) var seconds = 0.0
    private(set) var day = 0
    private(set) var hoursAt: [Int: Double] = [:]
    private(set) var houseDoneHours: Double?
    private(set) var coinsAt25: Int?
    private(set) var dayAt25: Int?
    private(set) var gotStuck = false
    private var dishes = 0

    static let secondsPerDay = 25.0 * 60
    static let objectSeconds = 8.0
    static let dishSeconds = 40.0
    static let shiftSeconds = 150.0
    static let visitSeconds = 30.0

    var hours: Double { seconds / 3600 }

    func play(untilLevel target: Int, maxDays: Int) {
        state.flags.insert(.welcomeGiftClaimed)
        earn(GameBalance.welcomeGift)
        _ = state.adoptFirstPet(.cat)
        while state.level < target && day < maxDays && !gotStuck {
            playDay()
        }
    }

    private func playDay() {
        day += 1
        let end = seconds + Self.secondsPerDay
        state.refreshDailyTasks(today: day, using: &generator)
        visitFriends()
        if !state.pets.isEmpty {
            state.recordTask(.petPets, today: day, count: GameBalance.dailyTaskTarget(.petPets))
        }
        while seconds < end && !gotStuck {
            if !renovate() {
                earnSomething()
            }
        }
        collectTasks()
    }

    /// Cleans, repairs or opens one thing. Returns false when there's nothing to do (or no coins for it).
    private func renovate() -> Bool {
        for object in HouseObjectID.allCases where state.unlockedRooms.contains(object.room) {
            switch state.stage(of: object) {
            case .dirty:
                if let reward = state.clean(object) {
                    earn(reward)
                    state.recordTask(.clean, today: day)
                    seconds += Self.objectSeconds
                    return true
                }
            case .clean:
                guard state.coins >= GameBalance.repairCost(for: object) else { continue }
                if case .repaired(let room) = state.repair(object) {
                    var reward = GameBalance.repairReward(for: object)
                    if let room { reward = reward + GameBalance.completionBonus(for: room) }
                    earn(reward)
                    state.recordTask(.repair, today: day)
                    seconds += Self.objectSeconds
                    return true
                }
            case .repaired:
                continue
            }
        }
        for room in RoomID.allCases where !state.unlockedRooms.contains(room) {
            guard case .available(let cost) = state.unlockStatus(for: room), state.coins >= cost else { continue }
            if state.unlock(room) == .unlocked {
                earn(GameBalance.unlockReward(for: room))
                _ = state.welcomeNewPets()
                seconds += Self.objectSeconds
                return true
            }
        }
        if houseDoneHours == nil && state.completedRooms.count == RoomID.allCases.count {
            houseDoneHours = hours
        }
        return false
    }

    private func earnSomething() {
        let jobs = JobID.allCases.filter { state.jobStatus($0) == .available }
        if !jobs.isEmpty && (!state.guestsCanVisit || Double.random(in: 0..<1, using: &generator) < 0.4) {
            work(in: jobs)
        } else if state.guestsCanVisit {
            serveGuest()
        } else {
            gotStuck = true
        }
    }

    private func work(in jobs: [JobID]) {
        // Takes turns between the open jobs.
        let job = jobs.min { (state.jobShifts[$0] ?? 0) < (state.jobShifts[$1] ?? 0) } ?? .nails
        guard var shift = state.makeShift(job, using: &generator) else {
            gotStuck = true
            return
        }
        shift.stars = Array(repeating: 2, count: shift.customers.count)
        guard let outcome = state.finishShift(shift) else {
            gotStuck = true
            return
        }
        earn(outcome.reward)
        state.recordTask(.workShift, today: day)
        state.recordTask(.drive, today: day)
        seconds += Self.shiftSeconds
    }

    private func serveGuest() {
        state.inviteGuests(using: &generator)
        guard let visit = state.guests.first else {
            gotStuck = true
            return
        }
        if case .missing = state.cookStatus(for: visit.wish), !state.buyMissing(for: visit.wish) {
            // Short of coins for the ingredients: the free oatmeal still pays a little.
            if let reward = state.cook(.oatmeal, stars: 2) {
                earn(reward)
                seconds += Self.dishSeconds
            } else {
                gotStuck = true
            }
            return
        }
        dishes += 1
        let stars = [2, 2, 3, 1][dishes % 4]
        guard let outcome = state.serve(visit.guest, stars: stars) else {
            gotStuck = true
            return
        }
        earn(outcome.reward)
        state.recordTask(.cook, today: day)
        state.recordTask(.serveGuest, today: day)
        if stars == 3 { state.recordTask(.perfectDish, today: day) }
        seconds += Self.dishSeconds
    }

    private func visitFriends() {
        for friend in FriendID.allCases where state.friendStatus(friend) == .available {
            if let outcome = state.doChore(for: friend, today: day) {
                earn(outcome.reward)
                state.recordTask(.helpFriend, today: day)
            }
            if state.count(of: friend.likes) == 0, state.spend(GameBalance.price(of: friend.likes)) {
                state.ingredients[friend.likes, default: 0] += 1
            }
            if let outcome = state.giveGift(to: friend, today: day) {
                earn(outcome.reward)
                state.recordTask(.giveGift, today: day)
            }
            seconds += Self.visitSeconds
        }
    }

    private func collectTasks() {
        for task in state.todaysTasks(today: day) where task.isDone {
            if let reward = state.claimDailyTask(task.kind, today: day) { earn(reward) }
        }
        if let reward = state.openDailyChest(today: day) { earn(reward) }
        for achievement in Achievement.allCases {
            while let reward = state.claimAchievement(achievement) {
                earn(reward)
            }
        }
    }

    private func earn(_ reward: Reward) {
        state.apply(reward)
        let level = state.level
        if level >= 2 {
            for reached in 2...level where hoursAt[reached] == nil {
                hoursAt[reached] = hours
            }
        }
        if level >= 25 && coinsAt25 == nil {
            coinsAt25 = state.coins
            dayAt25 = day
        }
    }
}
