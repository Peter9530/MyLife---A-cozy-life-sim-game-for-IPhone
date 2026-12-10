import Foundation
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
        let coinsAt25 = sim.coinsAtLevel[25] ?? 0
        reportBalance("Balance: level 5 after \(level5) h, house done after \(houseDone) h, level 15 after \(level15) h, "
              + "level 25 after \(level25) h on day \(sim.dayAtLevel[25] ?? 0) with \(coinsAt25) coins")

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

    @Test func theFarmIsBoughtSoonAfterItOpensAndHelpsTowardsTheZoo() {
        let sim = BalanceSimulation()
        sim.play(untilLevel: 40, maxDays: 300)

        let level40 = sim.hoursAt[40] ?? 99
        let coinsAt40 = sim.coinsAtLevel[40] ?? 0
        reportBalance("Balance: farm bought at level \(sim.farmBoughtAtLevel ?? 0), \(sim.state.farm?.fields.count ?? 0) fields, "
              + "level 40 after \(level40) h on day \(sim.dayAtLevel[40] ?? 0) with \(coinsAt40) coins")

        #expect(!sim.gotStuck)
        let boughtAt = sim.farmBoughtAtLevel ?? 99
        #expect(boughtAt >= GameBalance.farmUnlockLevel && boughtAt <= GameBalance.farmUnlockLevel + 5)
        #expect(level40 >= 12 && level40 <= 45)
        // Growing the farm is part of the road to the zoo.
        #expect((sim.state.farm?.fields.count ?? 0) > GameBalance.farmStartFields)
        // The zoo is about affordable when it unlocks, like the farm at level 25.
        #expect(coinsAt40 >= GameBalance.zooPrice / 2)
    }

    @Test func theZooIsBoughtSoonAfterItOpens() {
        let sim = BalanceSimulation()
        sim.play(untilLevel: 46, maxDays: 400)

        let boughtAt = sim.zooBoughtAtLevel ?? 99
        let animals = sim.state.zoo?.enclosures.count ?? 0
        let atForty = "level 40 on day \(sim.dayAtLevel[40] ?? 0) with \(sim.coinsAtLevel[40] ?? 0) coins"
        let bought = "zoo bought at level \(boughtAt) on day \(sim.zooBoughtOnDay ?? 0)"
        let tickets = sim.state.zoo?.ticketCoins ?? 0
        let after = "\(animals) animals and \(tickets) ticket coins by level \(sim.state.level) on day \(sim.day)"
        reportBalance("Balance: \(atForty), \(bought), \(after) (\(sim.hoursAt[46] ?? 99) h)")

        #expect(!sim.gotStuck)
        #expect(boughtAt >= GameBalance.zooUnlockLevel && boughtAt <= GameBalance.zooUnlockLevel + 4)
        // Animals are bought along the way, as their levels come.
        #expect(animals >= 3)
    }

    @Test func aDayAtTheZooIsAModestBonus() {
        // Three visits a day (0, 6 and 12 o'clock): fed each time, cash box emptied each time.
        // Happy hours a day: 6 + 6 + 2 (the night shift is capped at 8 hours, the last 6 of them hungry at half).
        let happyHours = 6.0 + 6.0 + 2.0 + GameBalance.zooHungryShare * 6.0
        var zooDay = 0.0
        for animal in ZooAnimalID.allCases {
            let economy = GameBalance.zooAnimal(animal)
            let profit = Double(economy.coinsPerHour) * happyHours - Double(3 * economy.feedCost)
            #expect(profit > 0, "\(animal)")
            if economy.price > 0 {
                // Each animal pays for itself in days to weeks: worth buying, but no money machine.
                let days = Double(economy.price) / profit
                #expect(days >= 3 && days <= 21, "\(animal): \(days) days")
            }
            zooDay += profit
        }
        var farmDay = 0
        let apples = GameBalance.crop(.apple)
        farmDay += GameBalance.farmMaxFields * 3 * (apples.yield * GameBalance.sellPrice(of: .apple) - apples.seedCost)
        for animal in FarmAnimal.allCases {
            let economy = GameBalance.animal(animal)
            farmDay += 3 * (economy.yield * GameBalance.sellPrice(of: animal.product) - economy.feedCost)
        }
        // About what a full farm gives.
        #expect(zooDay > Double(farmDay) / 2 && zooDay < Double(farmDay) * 2, "zoo \(zooDay), farm \(farmDay)")
        // The zoo itself is a goal, not an investment: it takes months to earn back.
        #expect(Double(GameBalance.zooPrice) / zooDay > 20)
    }

    @Test func aDayOnTheFarmIsABonusNextToPlaying() {
        // Three visits a day with apples in every field and every animal busy.
        var farmDay = 0
        let apples = GameBalance.crop(.apple)
        farmDay += GameBalance.farmMaxFields * 3 * (apples.yield * GameBalance.sellPrice(of: .apple) - apples.seedCost)
        for animal in FarmAnimal.allCases {
            let economy = GameBalance.animal(animal)
            farmDay += 3 * (economy.yield * GameBalance.sellPrice(of: animal.product) - economy.feedCost)
        }
        // 25 minutes of makeup shifts at job level 5 (2 stars), 150 s each.
        let shift = GameBalance.shiftBonus(.makeup, jobLevel: 5).coins + 3 * GameBalance.customerPay(.makeup, jobLevel: 5, stars: 2).coins
        let playDay = shift * 10
        #expect(farmDay > playDay / 5)
        #expect(farmDay < playDay)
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
    private(set) var coinsAtLevel: [Int: Int] = [:]
    private(set) var dayAtLevel: [Int: Int] = [:]
    private(set) var farmBoughtAtLevel: Int?
    private(set) var zooBoughtAtLevel: Int?
    private(set) var zooBoughtOnDay: Int?
    private let clockStart = Date(timeIntervalSinceReferenceDate: 800_000_000)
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
        // Three looks at the farm a day, six hours apart.
        for hour in [0.0, 6.0, 12.0] {
            let date = clockStart.addingTimeInterval(Double(day) * 86_400 + hour * 3_600)
            farmCheckIn(at: date)
            zooCheckIn(at: date)
        }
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

    /// Harvests and replants every field with apples, collects from and feeds the animals,
    /// sells the produce, and buys the farm or more of it when coins allow.
    private func farmCheckIn(at date: Date) {
        if state.farm == nil, case .available(let cost) = state.farmStatus, state.coins >= cost,
           let reward = state.buyFarm() {
            earn(reward)
            farmBoughtAtLevel = state.level
        }
        guard let farm = state.farm else { return }
        for index in farm.fields.indices {
            if let harvest = state.harvest(index, now: date) {
                earn(harvest.reward)
                state.recordTask(.harvest, today: day)
            }
            _ = state.plant(.apple, in: index, now: date)
        }
        for animal in FarmAnimal.allCases {
            if let harvest = state.collect(animal, now: date) {
                earn(harvest.reward)
                state.recordTask(.harvest, today: day)
            }
            _ = state.feed(animal, now: date)
        }
        for ingredient in IngredientID.allCases {
            if let reward = state.sellAll(ingredient) { earn(reward) }
        }
        // Spare coins go into the farm (a small reserve stays for ingredients).
        if let price = state.nextFieldPrice, state.coins >= price + 2_000 {
            _ = state.buyField()
        }
        for animal in FarmAnimal.allCases where state.farm?.animals[animal] == nil {
            if state.coins >= GameBalance.animal(animal).price + 2_000 {
                _ = state.buyAnimal(animal)
            }
        }
        seconds += 20
    }

    /// Buys the zoo when coins allow, empties the cash box, buys the animals as their levels come
    /// (keeping a small reserve) and feeds every hungry one.
    private func zooCheckIn(at date: Date) {
        if state.zoo == nil, case .available(let cost) = state.zooStatus, state.coins >= cost,
           let reward = state.buyZoo(now: date) {
            earn(reward)
            zooBoughtAtLevel = state.level
            zooBoughtOnDay = day
        }
        guard state.zoo != nil else { return }
        if let reward = state.collectZooCash(now: date) { earn(reward) }
        for animal in ZooAnimalID.allCases {
            if case .forSale(let price) = state.zooAnimalStage(animal, now: date), state.coins >= price + 2_000 {
                _ = state.buyZooAnimal(animal, now: date)
            }
            if let reward = state.feedZooAnimal(animal, now: date) {
                earn(reward)
                state.recordTask(.feedZooAnimals, today: day)
            }
        }
        seconds += 15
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
        for mark in [25, 40] where level >= mark && coinsAtLevel[mark] == nil {
            coinsAtLevel[mark] = state.coins
            dayAtLevel[mark] = day
        }
    }
}

/// Shows a line of the simulation's numbers. `print` from the test host never reaches the CI log,
/// so the line is also written next to the project (the simulator can write there), and CI prints those files.
func reportBalance(_ line: String) {
    print(line)
    let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let file = folder.appendingPathComponent("balance-report-\(UUID().uuidString).txt")
    try? Data((line + "\n").utf8).write(to: file)
}
