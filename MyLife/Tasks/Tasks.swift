import Foundation

// MARK: - Daily tasks

/// The things a daily task can ask for. The store reports each one as it happens.
enum DailyTaskKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case clean, repair, drive, petPets, cook, perfectDish, serveGuest, workShift, helpFriend, giveGift, harvest, feedZooAnimals

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .clean: "bubbles.and.sparkles.fill"
        case .repair: "hammer.fill"
        case .drive: "car.fill"
        case .petPets: "pawprint.fill"
        case .cook: "frying.pan.fill"
        case .perfectDish: "star.fill"
        case .serveGuest: "person.fill"
        case .workShift: "paintbrush.pointed.fill"
        case .helpFriend: "sparkles"
        case .giveGift: "gift.fill"
        case .harvest: "leaf.fill"
        case .feedZooAnimals: "pawprint.circle.fill"
        }
    }

    func title(target: Int) -> LocalizedStringResource {
        switch self {
        case .clean: "Gør \(target) ting rent"
        case .repair: "Reparér en ting i huset"
        case .drive: "Kør en tur i byen"
        case .petPets: "Klap dine kæledyr \(target) gange"
        case .cook: "Lav \(target) retter"
        case .perfectDish: "Lav en ret med 3 stjerner"
        case .serveGuest: "Servér for \(target) gæster"
        case .workShift: "Tag en vagt på arbejde"
        case .helpFriend: "Hjælp en ven med at rydde op"
        case .giveGift: "Giv en ven en gave"
        case .harvest: "Høst \(target) gange på gården"
        case .feedZooAnimals: "Fodr \(target) dyr i zoo"
        }
    }
}

struct DailyTask: Codable, Equatable, Sendable, Identifiable {
    var kind: DailyTaskKind
    var target: Int
    var progress = 0
    var claimed = false

    var id: String { kind.rawValue }
    var isDone: Bool { progress >= target }
}

/// Today's tasks (saved). A new set is drawn on the first launch of each day.
struct DailyTasks: Codable, Equatable, Sendable {
    var day: Int
    var tasks: [DailyTask]
    var chestClaimed = false

    var allClaimed: Bool { !tasks.isEmpty && tasks.allSatisfy { $0.claimed } }
}

// MARK: - Long-term goals

/// Goals that build up over the whole game, each in a few steps (`GameBalance.achievementSteps`).
/// Progress is read from the save itself, so older saves count what they've already done.
enum Achievement: String, Codable, CaseIterable, Sendable, Identifiable, CodingKeyRepresentable {
    case renovateRooms, cookDishes, serveGuests, bestGuestFriends, workShifts, bestFriends, decorate, pets, carPaints, harvests, zooAnimals

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .renovateRooms: "house.fill"
        case .cookDishes: "frying.pan.fill"
        case .serveGuests: "person.2.fill"
        case .bestGuestFriends: "heart.fill"
        case .workShifts: "paintbrush.pointed.fill"
        case .bestFriends: "heart.circle.fill"
        case .decorate: "sparkles"
        case .pets: "pawprint.fill"
        case .carPaints: "car.fill"
        case .harvests: "leaf.fill"
        case .zooAnimals: "pawprint.circle.fill"
        }
    }

    func title(target: Int) -> LocalizedStringResource {
        switch self {
        case .renovateRooms: "Sæt \(target) rum i stand"
        case .cookDishes: "Lav \(target) retter i alt"
        case .serveGuests: "Servér for gæster \(target) gange"
        case .bestGuestFriends: "Bliv bedste ven med \(target) gæster"
        case .workShifts: "Tag \(target) vagter"
        case .bestFriends: "Bliv bedste ven med \(target) venner"
        case .decorate: "Pynt huset med \(target) ting"
        case .pets: "Få \(target) kæledyr"
        case .carPaints: "Ej \(target) billakker"
        case .harvests: "Høst \(target) gange"
        case .zooAnimals: "Hav \(target) dyr i zoo"
        }
    }
}

extension GameState {

    // MARK: Daily tasks

    /// Task kinds the player can do right now (with what's unlocked).
    var availableDailyTaskKinds: [DailyTaskKind] {
        DailyTaskKind.allCases.filter { kind in
            switch kind {
            case .clean: !dirtyObjects.isEmpty
            case .repair: HouseObjectID.allCases.contains { unlockedRooms.contains($0.room) && stage(of: $0) != .repaired }
            case .drive: true
            case .petPets: !pets.isEmpty
            case .cook, .perfectDish: kitchenIsOpen
            case .serveGuest: guestsCanVisit
            case .workShift: JobID.allCases.contains { jobStatus($0) == .available }
            case .helpFriend, .giveGift: FriendID.allCases.contains { friendStatus($0) == .available }
            case .harvest: farm != nil
            case .feedZooAnimals: zoo != nil
            }
        }
    }

    private var dirtyObjects: [HouseObjectID] {
        HouseObjectID.allCases.filter { unlockedRooms.contains($0.room) && stage(of: $0) == .dirty }
    }

    /// Draws today's tasks if the saved ones are from another day. Returns true if it did.
    @discardableResult
    mutating func refreshDailyTasks<R: RandomNumberGenerator>(today: Int, using generator: inout R) -> Bool {
        guard dailyTasks?.day != today else { return false }
        var kinds = availableDailyTaskKinds
        kinds.shuffle(using: &generator)
        let dirty = dirtyObjects.count
        let tasks = kinds.prefix(GameBalance.dailyTaskCount).map { kind -> DailyTask in
            var target = GameBalance.dailyTaskTarget(kind)
            if kind == .clean { target = min(target, dirty) }
            return DailyTask(kind: kind, target: target)
        }
        dailyTasks = DailyTasks(day: today, tasks: Array(tasks))
        return true
    }

    /// Counts one more of `kind` towards today's tasks. Returns true if a task moved.
    @discardableResult
    mutating func recordTask(_ kind: DailyTaskKind, today: Int, count: Int = 1) -> Bool {
        guard var daily = dailyTasks, daily.day == today,
              let index = daily.tasks.firstIndex(where: { $0.kind == kind }),
              !daily.tasks[index].isDone else { return false }
        daily.tasks[index].progress = min(daily.tasks[index].target, daily.tasks[index].progress + max(0, count))
        dailyTasks = daily
        return true
    }

    func todaysTasks(today: Int) -> [DailyTask] {
        guard let daily = dailyTasks, daily.day == today else { return [] }
        return daily.tasks
    }

    mutating func claimDailyTask(_ kind: DailyTaskKind, today: Int) -> Reward? {
        guard var daily = dailyTasks, daily.day == today,
              let index = daily.tasks.firstIndex(where: { $0.kind == kind }),
              daily.tasks[index].isDone, !daily.tasks[index].claimed else { return nil }
        daily.tasks[index].claimed = true
        dailyTasks = daily
        return GameBalance.dailyTaskReward(level: level)
    }

    func canOpenDailyChest(today: Int) -> Bool {
        guard let daily = dailyTasks, daily.day == today else { return false }
        return daily.allClaimed && !daily.chestClaimed
    }

    func dailyChestIsOpen(today: Int) -> Bool {
        dailyTasks?.day == today && dailyTasks?.chestClaimed == true
    }

    /// The bonus chest for claiming all of today's tasks: coins + XP, and ingredients once the kitchen works.
    mutating func openDailyChest(today: Int) -> Reward? {
        guard canOpenDailyChest(today: today) else { return nil }
        dailyTasks?.chestClaimed = true
        if kitchenIsOpen {
            for (ingredient, amount) in GameBalance.dailyChestIngredients {
                ingredients[ingredient, default: 0] += amount
            }
        }
        return GameBalance.dailyChestReward(level: level)
    }

    // MARK: Long-term goals

    /// How far the player has come on a goal (its own measure: rooms, dishes, …).
    func achievementCount(_ achievement: Achievement) -> Int {
        switch achievement {
        case .renovateRooms: completedRooms.count
        case .cookDishes: dishesCooked
        case .serveGuests: friendship.values.reduce(0, +)
        case .bestGuestFriends: GuestID.allCases.filter { friendshipLevel(of: $0) >= GameBalance.maxFriendshipLevel }.count
        case .workShifts: jobShifts.values.reduce(0, +)
        case .bestFriends: FriendID.allCases.filter { friendLevel($0) >= GameBalance.maxFriendLevel }.count
        case .decorate: ownedDecor.count
        case .pets: pets.count
        case .carPaints: ownedCarPaints.count
        case .harvests: farm?.harvests ?? 0
        case .zooAnimals: zoo?.enclosures.count ?? 0
        }
    }

    /// Steps of a goal already claimed.
    func claimedSteps(_ achievement: Achievement) -> Int {
        min(achievementSteps[achievement] ?? 0, GameBalance.achievementSteps(achievement).count)
    }

    /// The count needed for the next step (nil when every step is claimed).
    func nextAchievementTarget(_ achievement: Achievement) -> Int? {
        let steps = GameBalance.achievementSteps(achievement)
        let claimed = claimedSteps(achievement)
        return claimed < steps.count ? steps[claimed] : nil
    }

    func canClaimAchievement(_ achievement: Achievement) -> Bool {
        guard let target = nextAchievementTarget(achievement) else { return false }
        return achievementCount(achievement) >= target
    }

    mutating func claimAchievement(_ achievement: Achievement) -> Reward? {
        guard canClaimAchievement(achievement) else { return nil }
        let step = claimedSteps(achievement) + 1
        achievementSteps[achievement] = step
        return GameBalance.achievementReward(step: step)
    }

    // MARK: Badge

    /// Something is waiting under "Opgaver".
    func hasClaimableTasks(today: Int) -> Bool {
        todaysTasks(today: today).contains { $0.isDone && !$0.claimed }
            || canOpenDailyChest(today: today)
            || Achievement.allCases.contains { canClaimAchievement($0) }
    }
}
