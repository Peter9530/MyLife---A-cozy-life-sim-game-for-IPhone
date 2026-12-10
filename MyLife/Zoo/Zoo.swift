import Foundation

/// An animal for the zoo. Each one draws visitors, whose tickets pile up in the cash box in real time.
enum ZooAnimalID: String, Codable, CaseIterable, Sendable, Identifiable, CodingKeyRepresentable {
    case penguins, monkeys, zebras, giraffes, lions, elephants

    var id: String { rawValue }

    var displayName: LocalizedStringResource {
        switch self {
        case .penguins: "Pingviner"
        case .monkeys: "Aber"
        case .zebras: "Zebraer"
        case .giraffes: "Giraffer"
        case .lions: "Løver"
        case .elephants: "Elefanter"
        }
    }

    var emoji: String {
        switch self {
        case .penguins: "🐧"
        case .monkeys: "🐒"
        case .zebras: "🦓"
        case .giraffes: "🦒"
        case .lions: "🦁"
        case .elephants: "🐘"
        }
    }
}

/// An owned animal's enclosure.
struct Enclosure: Codable, Equatable, Sendable {
    /// Visitor money counts from here: when the cash box was last emptied, or when the animal arrived.
    var collectedAt: Date
    /// The last feeding. The animal is happy (and draws all its visitors) for `GameBalance.zooHappyTime` after it.
    var fedAt: Date?

    init(collectedAt: Date, fedAt: Date? = nil) {
        self.collectedAt = collectedAt
        self.fedAt = fedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // A missing time only costs the visitors since then: the cash box never holds more than its cap.
        collectedAt = ((try? container.decodeIfPresent(Date.self, forKey: .collectedAt)) ?? nil) ?? .distantPast
        fedAt = (try? container.decodeIfPresent(Date.self, forKey: .fedAt)) ?? nil
    }
}

/// The zoo, once bought (saved).
struct ZooState: Codable, Equatable, Sendable {
    var enclosures: [ZooAnimalID: Enclosure]
    /// Coins ever taken from the cash box.
    var ticketCoins: Int

    init(enclosures: [ZooAnimalID: Enclosure], ticketCoins: Int = 0) {
        self.enclosures = enclosures
        self.ticketCoins = ticketCoins
    }

    /// A newly bought zoo: the penguins are already there.
    static func starter(now: Date) -> ZooState {
        var enclosures: [ZooAnimalID: Enclosure] = [:]
        for animal in GameBalance.zooStartAnimals {
            enclosures[animal] = Enclosure(collectedAt: now)
        }
        return ZooState(enclosures: enclosures)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var enclosures: [ZooAnimalID: Enclosure] = [:]
        if let raw = (try? container.decodeIfPresent([String: Enclosure].self, forKey: .enclosures)) ?? nil {
            for (key, enclosure) in raw {
                if let animal = ZooAnimalID(rawValue: key) { enclosures[animal] = enclosure }
            }
        }
        for animal in GameBalance.zooStartAnimals where enclosures[animal] == nil {
            enclosures[animal] = Enclosure(collectedAt: .distantPast)
        }
        self.enclosures = enclosures
        ticketCoins = max(0, (try? container.decodeIfPresent(Int.self, forKey: .ticketCoins)) ?? 0)
    }
}

enum ZooAnimalStage: Equatable, Sendable {
    /// Comes to the zoo at a higher level.
    case needsLevel(Int)
    case forSale(price: Int)
    /// Draws only half its visitors until it's fed.
    case hungry
    case happy(remaining: TimeInterval, progress: Double)
}

extension GameState {

    var zooStatus: ExpansionStatus {
        if zoo != nil { return .owned }
        if level < GameBalance.zooUnlockLevel { return .needsLevel(GameBalance.zooUnlockLevel) }
        return .available(cost: GameBalance.zooPrice)
    }

    /// Buys the zoo (with the penguins). Returns the reward, or nil if it can't be bought.
    mutating func buyZoo(now: Date) -> Reward? {
        guard case .available(let cost) = zooStatus, spend(cost) else { return nil }
        zoo = .starter(now: now)
        return GameBalance.zooPurchaseReward
    }

    func zooAnimalStage(_ animal: ZooAnimalID, now: Date) -> ZooAnimalStage {
        let economy = GameBalance.zooAnimal(animal)
        guard let enclosure = zoo?.enclosures[animal] else {
            return level < economy.level ? .needsLevel(economy.level) : .forSale(price: economy.price)
        }
        guard let fedAt = enclosure.fedAt else { return .hungry }
        let total = GameBalance.zooHappyTime
        // A clock set back counts as just fed.
        let elapsed = max(0, now.timeIntervalSince(fedAt))
        if elapsed >= total { return .hungry }
        return .happy(remaining: total - elapsed, progress: 1 - elapsed / total)
    }

    /// Coins waiting in the cash box (whole coins).
    func zooCash(now: Date) -> Int {
        guard let zoo else { return 0 }
        let total = zoo.enclosures.reduce(0.0) { sum, entry in
            sum + Self.ticketMoney(for: entry.key, in: entry.value, now: now)
        }
        return Int(total)
    }

    /// How full the cash box is (1 when the oldest enclosure has waited for the whole cap).
    func zooCashFill(now: Date) -> Double {
        guard let oldest = zoo?.enclosures.values.map(\.collectedAt).min() else { return 0 }
        return min(1, max(0, now.timeIntervalSince(oldest)) / GameBalance.zooCashCap)
    }

    /// One animal's visitors since the cash box was last emptied: full price while it's happy,
    /// half while it's hungry, and never for longer than the cash box's cap.
    private static func ticketMoney(for animal: ZooAnimalID, in enclosure: Enclosure, now: Date) -> Double {
        let start = max(enclosure.collectedAt, now.addingTimeInterval(-GameBalance.zooCashCap))
        let span = now.timeIntervalSince(start)
        guard span > 0 else { return 0 }
        var happy = 0.0
        if let fedAt = enclosure.fedAt {
            let happyEnd = fedAt.addingTimeInterval(GameBalance.zooHappyTime)
            happy = max(0, min(now, happyEnd).timeIntervalSince(max(start, fedAt)))
        }
        // Multiplied before dividing, so whole hours give whole coins exactly.
        let rate = Double(GameBalance.zooAnimal(animal).coinsPerHour)
        return rate * (happy + GameBalance.zooHungryShare * (span - happy)) / 3_600
    }

    /// Empties the cash box. Returns the coins, or nil if there's not a whole coin yet.
    mutating func collectZooCash(now: Date) -> Reward? {
        let coins = zooCash(now: now)
        guard coins > 0, var zoo else { return nil }
        for (animal, enclosure) in zoo.enclosures {
            // Never back in time: a clock set back mustn't pay the same visitors twice.
            let collectedAt = max(enclosure.collectedAt, now)
            zoo.enclosures[animal]?.collectedAt = collectedAt
        }
        zoo.ticketCoins += coins
        self.zoo = zoo
        return Reward(coins: coins)
    }

    /// Feeds a hungry animal (pays for the food). Returns the XP, or nil if it can't be fed.
    mutating func feedZooAnimal(_ animal: ZooAnimalID, now: Date) -> Reward? {
        guard zooAnimalStage(animal, now: now) == .hungry else { return nil }
        let economy = GameBalance.zooAnimal(animal)
        guard spend(economy.feedCost) else { return nil }
        zoo?.enclosures[animal]?.fedAt = now
        return Reward(xp: economy.xp)
    }

    /// Buys an animal for the zoo. Its visitors start paying now.
    mutating func buyZooAnimal(_ animal: ZooAnimalID, now: Date) -> Bool {
        guard case .forSale(let price) = zooAnimalStage(animal, now: now), zoo != nil, spend(price) else { return false }
        zoo?.enclosures[animal] = Enclosure(collectedAt: now)
        return true
    }
}
