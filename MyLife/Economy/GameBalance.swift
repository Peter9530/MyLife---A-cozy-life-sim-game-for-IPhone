import Foundation

/// The single source of truth for every tunable number in the game:
/// prices, rewards, the XP curve and unlock levels.
/// Change numbers here (and note why in `Hukommelse/balance.md`).
enum GameBalance {

    // MARK: - New game

    static let startingCoins = 150
    static let startingRooms: Set<RoomID> = [.livingRoom, .kitchen]

    // MARK: - Levels & XP

    static let maxLevel = 60
    static let maxCoins = 99_999_999

    /// XP needed to go from `level` to `level + 1`.
    /// Gentle start (30, 55, 100, 160 …) that grows steadily so later levels feel earned.
    /// Milestone 9 raised the exponent from 1.35 to 1.5: the house alone now reaches about level 9,
    /// so the bedroom and garden also need cooking, jobs or friends (see `BalanceTests`).
    static func xpToNextLevel(from level: Int) -> Int {
        let l = Double(max(1, level))
        let raw = 30.0 + 25.0 * pow(l - 1.0, 1.5)
        return Int((raw / 5.0).rounded()) * 5
    }

    // MARK: - Rooms

    /// Player level at which a room *can* be unlocked.
    static func unlockLevel(for room: RoomID) -> Int {
        switch room {
        case .livingRoom, .kitchen: 1
        case .bathroom: 6
        case .bedroom: 8
        case .garden: 11
        }
    }

    /// Coins needed to take the boards off a locked room (once its level is reached
    /// and every open room is renovated).
    static func unlockCost(for room: RoomID) -> Int {
        switch room {
        case .livingRoom, .kitchen: 0
        case .bathroom: 150
        case .bedroom: 180
        case .garden: 250
        }
    }

    /// XP for opening a room.
    static func unlockReward(for room: RoomID) -> Reward {
        switch room {
        case .livingRoom, .kitchen: Reward()
        case .bathroom: Reward(xp: 30)
        case .bedroom: Reward(xp: 50)
        case .garden: Reward(xp: 80)
        }
    }

    /// Paid once when the last object in a room is repaired.
    /// The two starting rooms together land the player exactly on the bathroom's level.
    static func completionBonus(for room: RoomID) -> Reward {
        switch room {
        case .livingRoom, .kitchen: Reward(coins: 120, xp: 65)
        case .bathroom: Reward(coins: 250, xp: 100)
        case .bedroom: Reward(coins: 350, xp: 300)
        case .garden: Reward(coins: 400, xp: 300)
        }
    }

    // MARK: - Cleaning & repairing

    /// Taps needed to scrub a dirty object clean.
    static let scrubsToClean = 3

    struct ObjectEconomy: Sendable {
        /// Earned when the object is scrubbed clean (free).
        let clean: Reward
        /// Coins the repair costs.
        let repairCost: Int
        /// XP earned by repairing.
        let repairXP: Int
    }

    /// Until jobs arrive (milestone 6) cleaning is the only coin income, so in every room
    /// the cleaning coins plus what the player carries in must cover all repairs.
    /// `RenovationTests.fullHousePlaythroughNeverGetsStuck` checks this.
    static func economy(for object: HouseObjectID) -> ObjectEconomy {
        switch object {
        // Living room + kitchen: the player starts with 150 + 100 (gift) coins.
        case .sofa: ObjectEconomy(clean: Reward(coins: 15, xp: 15), repairCost: 55, repairXP: 55)
        case .rug: ObjectEconomy(clean: Reward(coins: 10, xp: 10), repairCost: 30, repairXP: 35)
        case .lamp: ObjectEconomy(clean: Reward(coins: 10, xp: 10), repairCost: 30, repairXP: 35)
        case .picture: ObjectEconomy(clean: Reward(coins: 10, xp: 10), repairCost: 30, repairXP: 35)
        case .fridge: ObjectEconomy(clean: Reward(coins: 15, xp: 15), repairCost: 55, repairXP: 55)
        case .counter: ObjectEconomy(clean: Reward(coins: 15, xp: 15), repairCost: 55, repairXP: 55)
        case .stove: ObjectEconomy(clean: Reward(coins: 15, xp: 15), repairCost: 55, repairXP: 55)
        // Bathroom
        case .bathtub: ObjectEconomy(clean: Reward(coins: 35, xp: 30), repairCost: 90, repairXP: 120)
        case .sink: ObjectEconomy(clean: Reward(coins: 30, xp: 25), repairCost: 70, repairXP: 110)
        case .mirror: ObjectEconomy(clean: Reward(coins: 20, xp: 20), repairCost: 35, repairXP: 80)
        // Bedroom
        case .bed: ObjectEconomy(clean: Reward(coins: 60, xp: 60), repairCost: 110, repairXP: 330)
        case .wardrobe: ObjectEconomy(clean: Reward(coins: 50, xp: 50), repairCost: 80, repairXP: 300)
        case .nightstand: ObjectEconomy(clean: Reward(coins: 40, xp: 40), repairCost: 30, repairXP: 210)
        // Garden
        case .fence: ObjectEconomy(clean: Reward(coins: 80, xp: 80), repairCost: 140, repairXP: 300)
        case .bench: ObjectEconomy(clean: Reward(coins: 60, xp: 60), repairCost: 100, repairXP: 260)
        case .mailbox: ObjectEconomy(clean: Reward(coins: 50, xp: 50), repairCost: 50, repairXP: 200)
        }
    }

    static func cleanReward(for object: HouseObjectID) -> Reward { economy(for: object).clean }
    static func repairCost(for object: HouseObjectID) -> Int { economy(for: object).repairCost }
    static func repairReward(for object: HouseObjectID) -> Reward { Reward(xp: economy(for: object).repairXP) }

    // MARK: - Pets

    /// How many pets live in the house: the one picked at the start, plus one per room opened since.
    /// Pets are free; they are a reward for growing the home, not a coin sink.
    static func petCapacity(unlockedRooms: Set<RoomID>) -> Int {
        1 + unlockedRooms.subtracting(startingRooms).count
    }

    // MARK: - Cooking

    static func price(of ingredient: IngredientID) -> Int {
        switch ingredient {
        case .flour: 4
        case .egg: 5
        case .milk: 4
        case .honey: 8
        case .tomato: 5
        case .cheese: 10
        case .apple: 6
        case .potato: 4
        }
    }

    struct RecipeEconomy: Sendable {
        let level: Int
        let ingredients: [IngredientID: Int]
        /// What a 2-star dish sells for.
        let coins: Int
        let xp: Int
    }

    /// Cooking is the first repeatable income: every dish sells for about twice its ingredients.
    /// Havregrød needs nothing, so a player with no coins can always earn some.
    static func recipe(_ recipe: RecipeID) -> RecipeEconomy {
        switch recipe {
        case .oatmeal: RecipeEconomy(level: 1, ingredients: [:], coins: 8, xp: 3)
        case .pancakes: RecipeEconomy(level: 1, ingredients: [.flour: 1, .egg: 1, .milk: 1], coins: 30, xp: 12)
        case .tomatoSoup: RecipeEconomy(level: 2, ingredients: [.tomato: 2, .milk: 1], coins: 34, xp: 15)
        case .pizza: RecipeEconomy(level: 3, ingredients: [.flour: 1, .tomato: 1, .cheese: 1], coins: 45, xp: 20)
        case .applePie: RecipeEconomy(level: 4, ingredients: [.flour: 1, .apple: 2, .honey: 1], coins: 58, xp: 26)
        case .bakedPotato: RecipeEconomy(level: 5, ingredients: [.potato: 2, .cheese: 1, .milk: 1], coins: 50, xp: 30)
        case .layerCake: RecipeEconomy(level: 7, ingredients: [.flour: 1, .egg: 2, .honey: 1, .milk: 1], coins: 80, xp: 45)
        }
    }

    /// Ingredients a recipe needs, priced.
    static func ingredientCost(of recipe: RecipeID) -> Int {
        self.recipe(recipe).ingredients.reduce(0) { $0 + price(of: $1.key) * $1.value }
    }

    /// The mini-game result (1–3 stars) scales what the dish is worth.
    static func dishReward(_ recipe: RecipeID, stars: Int) -> Reward {
        let economy = self.recipe(recipe)
        let factor: Double
        switch stars {
        case ...1: factor = 0.75
        case 2: factor = 1.0
        default: factor = 1.3
        }
        return Reward(coins: Int((Double(economy.coins) * factor).rounded()),
                      xp: Int((Double(economy.xp) * factor).rounded()))
    }

    /// 3 stars for a flawless run, 2 for at least half the points, otherwise 1.
    static func stars(for grades: [StepGrade]) -> Int {
        guard !grades.isEmpty else { return 2 }
        let points = grades.reduce(0) { $0 + $1.points }
        let best = grades.count * StepGrade.perfect.points
        if points >= best { return 3 }
        if points * 2 >= best { return 2 }
        return 1
    }

    /// Timing bar: distance from the middle (0...0.5) that counts as perfect / good.
    static let perfectZone = 0.09
    static let goodZone = 0.22
    /// Seconds for the marker to go across and back.
    static let stirPeriod: TimeInterval = 1.8
    static let bakePeriod: TimeInterval = 1.3

    // MARK: - Decorations

    static func decorPrice(_ decor: DecorID) -> Int {
        switch decor {
        case .plant: 60
        case .clock: 90
        case .herbs: 50
        case .cakeStand: 80
        case .towels: 120
        case .teddy: 150
        case .birdbath: 220
        case .gnome: 260
        case .gramophone, .copperPans, .rubberDuck, .fairyLights, .birdhouse: 0
        }
    }

    /// One-time XP for buying a decoration.
    static func decorXP(_ decor: DecorID) -> Int {
        switch decor {
        case .plant: 15
        case .clock: 20
        case .herbs: 12
        case .cakeStand: 18
        case .towels: 25
        case .teddy: 30
        case .birdbath: 40
        case .gnome: 50
        case .gramophone, .copperPans, .rubberDuck, .fairyLights, .birdhouse: 60
        }
    }

    /// Level needed (besides the room being open).
    static func decorLevel(_ decor: DecorID) -> Int {
        switch decor {
        case .plant, .herbs: 2
        case .clock: 3
        case .cakeStand: 4
        case .towels, .teddy, .birdbath, .gnome: 1
        case .gramophone, .copperPans, .rubberDuck, .fairyLights, .birdhouse: 1
        }
    }

    // MARK: - Guests

    /// How many guests can wait in front of the house at once.
    static func guestSlots(level: Int) -> Int {
        1 + (level >= 4 ? 1 : 0) + (level >= 7 ? 1 : 0)
    }

    /// Chance that a guest wishes for their favourite dish (when the player can cook it).
    static let favoriteWishChance = 0.5

    /// Serving a guest pays this much more than selling the dish.
    static let guestBonus = 1.5

    static func guestReward(_ recipe: RecipeID, stars: Int) -> Reward {
        let dish = dishReward(recipe, stars: stars)
        return Reward(coins: Int((Double(dish.coins) * guestBonus).rounded()),
                      xp: Int((Double(dish.xp) * guestBonus).rounded()))
    }

    /// Times a guest must be served to reach friendship level 1, 2, 3.
    static let friendshipThresholds = [2, 5, 10]

    static var maxFriendshipLevel: Int { friendshipThresholds.count }

    static func friendshipLevel(serves: Int) -> Int {
        friendshipThresholds.filter { serves >= $0 }.count
    }

    /// Serves still needed for the next friendship level (nil at the top level).
    static func servesToNextFriendshipLevel(serves: Int) -> Int? {
        friendshipThresholds.first { $0 > serves }.map { $0 - serves }
    }

    /// The thank-you gift when a guest reaches a new friendship level.
    static func friendshipGift(level: Int) -> Reward {
        switch level {
        case ...1: Reward(coins: 40, xp: 20)
        case 2: Reward(coins: 90, xp: 45)
        default: Reward(coins: 200, xp: 100)
        }
    }

    /// Each friendship gift also holds two portions of ingredients for the guest's favourite dish.
    static func friendshipGiftIngredients(for guest: GuestID) -> [IngredientID: Int] {
        recipe(guest.favorite).ingredients.mapValues { $0 * 2 }
    }

    // MARK: - Jobs

    /// Player level a job needs.
    static func jobUnlockLevel(_ job: JobID) -> Int {
        switch job {
        case .nails: 2
        case .makeup: 2
        }
    }

    /// Another job that must reach a job level first.
    static func jobPrerequisite(_ job: JobID) -> (job: JobID, level: Int)? {
        switch job {
        case .nails: nil
        case .makeup: (.nails, 3)
        }
    }

    static let customersPerShift = 3

    /// Chance that a customer wants an art (or sticker) on top of the colour.
    static let artWishChance = 0.7

    /// Shifts needed for job level 2, 3, 4, 5.
    static let jobLevelThresholds = [2, 5, 9, 14]

    static var maxJobLevel: Int { jobLevelThresholds.count + 1 }

    static func jobLevel(shifts: Int) -> Int {
        1 + jobLevelThresholds.filter { shifts >= $0 }.count
    }

    /// Shifts still needed for the next job level (nil at the top level).
    static func shiftsToNextJobLevel(shifts: Int) -> Int? {
        jobLevelThresholds.first { $0 > shifts }.map { $0 - shifts }
    }

    /// Job level at which a colour is learned (same in both jobs).
    static func colorJobLevel(_ color: BeautyColor) -> Int {
        switch color {
        case .coral, .rose, .sky, .mint: 1
        case .lavender: 2
        case .butter: 3
        case .gold: 4
        case .cocoa: 5
        }
    }

    /// Job level at which a nail art (or cheek sticker) is learned.
    static func artJobLevel(_ art: NailArt) -> Int {
        switch art {
        case .dots, .heart: 1
        case .stripe: 2
        case .tip: 3
        case .star: 4
        }
    }

    /// Pay for one customer; stars scale it like dishes (0.75× / 1× / 1.3×).
    static func customerPay(_ job: JobID, jobLevel: Int, stars: Int) -> Reward {
        let step = max(0, jobLevel - 1)
        let base: Reward
        switch job {
        case .nails: base = Reward(coins: 22 + 5 * step, xp: 12 + 3 * step)
        case .makeup: base = Reward(coins: 36 + 6 * step, xp: 18 + 4 * step)
        }
        let factor: Double
        switch stars {
        case ...1: factor = 0.75
        case 2: factor = 1.0
        default: factor = 1.3
        }
        return Reward(coins: Int((Double(base.coins) * factor).rounded()), xp: Int((Double(base.xp) * factor).rounded()))
    }

    /// Extra pay for finishing all customers in a shift.
    static func shiftBonus(_ job: JobID, jobLevel: Int) -> Reward {
        let step = max(0, jobLevel - 1)
        switch job {
        case .nails: return Reward(coins: 30 + 6 * step, xp: 14 + 3 * step)
        case .makeup: return Reward(coins: 45 + 7 * step, xp: 22 + 4 * step)
        }
    }

    // MARK: - Town & car

    /// How fast the car drives on the town map (map points per second).
    static let carSpeed: CGFloat = 260

    static func carPaintPrice(_ paint: CarPaint) -> Int {
        switch paint {
        case .red: 0
        case .blue: 120
        case .green: 160
        case .yellow: 220
        case .purple: 300
        case .brown: 380
        case .gold: 600
        }
    }

    static func carPaintLevel(_ paint: CarPaint) -> Int {
        switch paint {
        case .red, .blue: 1
        case .green: 3
        case .yellow: 5
        case .purple: 7
        case .brown: 9
        case .gold: 12
        }
    }

    /// One-time XP for buying a paint.
    static func carPaintXP(_ paint: CarPaint) -> Int {
        switch paint {
        case .red: 0
        case .blue: 15
        case .green: 20
        case .yellow: 25
        case .purple: 30
        case .brown: 35
        case .gold: 60
        }
    }

    // MARK: - Friends

    /// Player level at which the "Venner" place opens (the first friend's level).
    static var friendsUnlockLevel: Int { FriendID.allCases.map(\.unlockLevel).min() ?? 5 }

    /// Hearts needed for friendship level 1, 2, 3.
    static let friendLevelThresholds = [3, 7, 12]

    static var maxFriendLevel: Int { friendLevelThresholds.count }

    static func friendLevel(hearts: Int) -> Int {
        friendLevelThresholds.filter { hearts >= $0 }.count
    }

    static func heartsToNextFriendLevel(hearts: Int) -> Int? {
        friendLevelThresholds.first { $0 > hearts }.map { $0 - hearts }
    }

    /// Pay for tidying up at a friend's home.
    static func choreReward(friendLevel: Int) -> Reward {
        Reward(coins: 30 + 5 * friendLevel, xp: 15 + 3 * friendLevel)
    }

    /// Giving a gift is mostly about the heart; a little XP too.
    static let friendGiftReward = Reward(xp: 10)

    /// Thank-you when a friendship level is reached (the top level also brings the friend's unique decoration).
    static func friendLevelGift(level: Int) -> Reward {
        switch level {
        case ...1: Reward(coins: 50, xp: 25)
        case 2: Reward(coins: 100, xp: 50)
        default: Reward(coins: 150, xp: 80)
        }
    }

    /// Things to tidy at a friend's home per visit.
    static let choreItems = 5

    // MARK: - Tasks

    static let dailyTaskCount = 3

    /// How many times a daily task must be done.
    static func dailyTaskTarget(_ kind: DailyTaskKind) -> Int {
        switch kind {
        case .clean: 3
        case .petPets: 5
        case .cook, .serveGuest: 2
        case .harvest: 3
        case .feedZooAnimals: 2
        case .repair, .drive, .perfectDish, .workShift, .helpFriend, .giveGift: 1
        }
    }

    /// Each daily task (grows with the level so it stays worth doing).
    static func dailyTaskReward(level: Int) -> Reward {
        Reward(coins: 10 + 3 * level, xp: 8 + 2 * level)
    }

    /// The chest for finishing all of today's tasks.
    static func dailyChestReward(level: Int) -> Reward {
        Reward(coins: 40 + 6 * level, xp: 20 + 4 * level)
    }

    /// The chest also holds pancake ingredients once the kitchen works.
    static let dailyChestIngredients: [IngredientID: Int] = [.flour: 2, .egg: 2, .milk: 2]

    /// Long-term goals: what each step needs (the count is the goal's own measure).
    static func achievementSteps(_ achievement: Achievement) -> [Int] {
        switch achievement {
        case .renovateRooms: [1, 3, 5]
        case .cookDishes: [10, 50, 150]
        case .serveGuests: [5, 25, 60]
        case .bestGuestFriends: [1, 3, 6]
        case .workShifts: [3, 15, 40]
        case .bestFriends: [1, 3, 5]
        case .decorate: [2, 5, 10]
        case .pets: [2, 3, 4]
        case .carPaints: [2, 4, 7]
        case .harvests: [10, 100, 400]
        case .zooAnimals: [2, 4, 6]
        }
    }

    /// Reward for reaching step 1, 2, 3 … of a long-term goal.
    static func achievementReward(step: Int) -> Reward {
        Reward(coins: 100 * step, xp: 50 * step)
    }

    // MARK: - Farm

    struct CropEconomy: Sendable {
        let seedCost: Int
        let growTime: TimeInterval
        /// Units of the product per harvest.
        let yield: Int
        let xp: Int
    }

    /// Short crops for while you play, long ones for while you're away.
    /// Profit per harvest (selling at market price): wheat 10, tomatoes 25, potatoes 34, apples 80.
    static func crop(_ crop: CropID) -> CropEconomy {
        switch crop {
        case .wheat: CropEconomy(seedCost: 2, growTime: 3 * 60, yield: 3, xp: 3)
        case .tomato: CropEconomy(seedCost: 5, growTime: 15 * 60, yield: 6, xp: 8)
        case .potato: CropEconomy(seedCost: 6, growTime: 60 * 60, yield: 10, xp: 15)
        case .apple: CropEconomy(seedCost: 10, growTime: 4 * 60 * 60, yield: 15, xp: 40)
        }
    }

    struct AnimalEconomy: Sendable {
        let price: Int
        let feedCost: Int
        let time: TimeInterval
        let yield: Int
        let xp: Int
    }

    static func animal(_ animal: FarmAnimal) -> AnimalEconomy {
        switch animal {
        case .hens: AnimalEconomy(price: 0, feedCost: 5, time: 20 * 60, yield: 6, xp: 8)
        case .cow: AnimalEconomy(price: 3_000, feedCost: 10, time: 60 * 60, yield: 10, xp: 15)
        case .bees: AnimalEconomy(price: 6_000, feedCost: 10, time: 3 * 60 * 60, yield: 10, xp: 30)
        }
    }

    static let farmStartFields = 3
    static let farmMaxFields = 8
    static let farmStartAnimals: [FarmAnimal] = [.hens]

    /// The next field's price when `owned` fields are owned (nil when the farm is full).
    static func fieldPrice(owned: Int) -> Int? {
        let prices = [1_500, 2_500, 4_000, 6_000, 9_000]
        let index = owned - farmStartFields
        return prices.indices.contains(index) ? prices[index] : nil
    }

    /// XP for buying the farm.
    static let farmPurchaseReward = Reward(xp: 250)

    /// The market buys anything from the pantry at the price it sells it for (so buying to sell earns nothing).
    static func sellPrice(of ingredient: IngredientID) -> Int {
        price(of: ingredient)
    }

    // MARK: - Zoo

    struct ZooAnimalEconomy: Sendable {
        /// The level it comes to the zoo at.
        let level: Int
        let price: Int
        /// Ticket coins an hour while it's happy (half while it's hungry).
        let coinsPerHour: Int
        let feedCost: Int
        /// XP for each feeding.
        let xp: Int
    }

    /// A modest, steady income: a full zoo fed three times a day gives about 4.000 coins a day,
    /// and each animal pays for itself in about one to two weeks. The animals are mostly a collection to complete.
    static func zooAnimal(_ animal: ZooAnimalID) -> ZooAnimalEconomy {
        switch animal {
        case .penguins: ZooAnimalEconomy(level: 40, price: 0, coinsPerHour: 20, feedCost: 10, xp: 20)
        case .monkeys: ZooAnimalEconomy(level: 41, price: 2_500, coinsPerHour: 30, feedCost: 15, xp: 25)
        case .zebras: ZooAnimalEconomy(level: 43, price: 4_000, coinsPerHour: 35, feedCost: 20, xp: 30)
        case .giraffes: ZooAnimalEconomy(level: 45, price: 6_000, coinsPerHour: 40, feedCost: 25, xp: 35)
        case .lions: ZooAnimalEconomy(level: 48, price: 8_000, coinsPerHour: 45, feedCost: 30, xp: 40)
        case .elephants: ZooAnimalEconomy(level: 50, price: 12_000, coinsPerHour: 50, feedCost: 35, xp: 50)
        }
    }

    static let zooStartAnimals: [ZooAnimalID] = [.penguins]
    /// How long an animal stays happy after a feeding.
    static let zooHappyTime: TimeInterval = 6 * 60 * 60
    /// A hungry animal still draws this share of its visitors.
    static let zooHungryShare = 0.5
    /// The cash box holds at most this many hours of tickets: come back at least that often.
    static let zooCashCap: TimeInterval = 8 * 60 * 60

    /// XP for buying the zoo.
    static let zooPurchaseReward = Reward(xp: 400)

    // MARK: - Expansions (long-term goals)

    static let farmUnlockLevel = 25
    /// Balanced (milestone 9) so a player who doesn't save on purpose has about this much at the unlock level.
    static let farmPrice = 40_000
    static let zooUnlockLevel = 40
    /// Balanced (milestone 11) like the farm: about what a player has at the unlock level (with the farm, ~85.000).
    static let zooPrice = 90_000

    // MARK: - Rewards

    /// The gift waiting in the living room on the very first launch.
    /// Exactly enough XP for level 2, so the first minute ends with a level-up.
    static let welcomeGift = Reward(coins: 100, xp: 30)

    // MARK: - Unlock announcements

    /// What becomes available when the player reaches `level` (shown in the level-up popup).
    static func unlocks(atLevel level: Int) -> [UnlockInfo] {
        var result: [UnlockInfo] = RoomID.allCases
            .filter { unlockLevel(for: $0) == level && !startingRooms.contains($0) }
            .map { UnlockInfo(icon: $0.icon, title: $0.displayName) }
        result += RecipeID.allCases
            .filter { level > 1 && recipe($0).level == level }
            .map { UnlockInfo(icon: "frying.pan.fill", title: $0.displayName) }
        result += JobID.allCases
            .filter { level > 1 && jobUnlockLevel($0) == level && jobPrerequisite($0) == nil }
            .map { UnlockInfo(icon: $0.icon, title: $0.displayName) }
        if level > 1 && guestSlots(level: level) > guestSlots(level: level - 1) {
            result.append(UnlockInfo(icon: "person.2.fill", title: "Plads til en gæst mere"))
        }
        if level == farmUnlockLevel { result.append(UnlockInfo(icon: "leaf.fill", title: "Gården kan købes")) }
        if level == zooUnlockLevel { result.append(UnlockInfo(icon: "pawprint.fill", title: "Zoo kan købes")) }
        return result
    }
}

struct UnlockInfo: Sendable {
    let icon: String
    let title: LocalizedStringResource
}
