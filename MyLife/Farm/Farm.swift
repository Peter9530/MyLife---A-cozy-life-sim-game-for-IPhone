import Foundation

/// A crop for the farm's fields. It grows in real time and is harvested into the pantry.
enum CropID: String, Codable, CaseIterable, Sendable, Identifiable {
    case wheat, tomato, potato, apple

    var id: String { rawValue }

    /// What a harvest puts in the pantry.
    var product: IngredientID {
        switch self {
        case .wheat: .flour
        case .tomato: .tomato
        case .potato: .potato
        case .apple: .apple
        }
    }

    var displayName: LocalizedStringResource {
        switch self {
        case .wheat: "Hvede"
        case .tomato: "Tomatplanter"
        case .potato: "Kartofler"
        case .apple: "Æbletræ"
        }
    }

    var emoji: String {
        switch self {
        case .wheat: "🌾"
        case .tomato: "🍅"
        case .potato: "🥔"
        case .apple: "🍎"
        }
    }
}

/// A farm animal: feed it, wait, and collect what it gives.
enum FarmAnimal: String, Codable, CaseIterable, Sendable, Identifiable, CodingKeyRepresentable {
    case hens, cow, bees

    var id: String { rawValue }

    var product: IngredientID {
        switch self {
        case .hens: .egg
        case .cow: .milk
        case .bees: .honey
        }
    }

    var displayName: LocalizedStringResource {
        switch self {
        case .hens: "Høns"
        case .cow: "Ko"
        case .bees: "Bier"
        }
    }

    var emoji: String {
        switch self {
        case .hens: "🐔"
        case .cow: "🐄"
        case .bees: "🐝"
        }
    }
}

/// One field: empty, or a crop planted at a time.
struct FieldPlot: Codable, Equatable, Sendable {
    var crop: CropID?
    var plantedAt: Date?

    init(crop: CropID? = nil, plantedAt: Date? = nil) {
        self.crop = crop
        self.plantedAt = plantedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let crop = ((try? container.decodeIfPresent(String.self, forKey: .crop)) ?? nil).flatMap(CropID.init(rawValue:))
        let plantedAt = (try? container.decodeIfPresent(Date.self, forKey: .plantedAt)) ?? nil
        // Half a planting (unknown crop from a newer build, no time) is just an empty field.
        if let crop, let plantedAt {
            self.crop = crop
            self.plantedAt = plantedAt
        } else {
            self.crop = nil
            self.plantedAt = nil
        }
    }
}

/// An owned animal; `fedAt` is set while it's making something.
struct AnimalPen: Codable, Equatable, Sendable {
    var fedAt: Date?

    init(fedAt: Date? = nil) {
        self.fedAt = fedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        fedAt = (try? container.decodeIfPresent(Date.self, forKey: .fedAt)) ?? nil
    }
}

/// The farm, once bought (saved).
struct FarmState: Codable, Equatable, Sendable {
    var fields: [FieldPlot]
    var animals: [FarmAnimal: AnimalPen]
    /// Harvests and collections ever made (for the long-term goal).
    var harvests: Int

    init(fields: [FieldPlot], animals: [FarmAnimal: AnimalPen], harvests: Int = 0) {
        self.fields = fields
        self.animals = animals
        self.harvests = harvests
    }

    /// A newly bought farm.
    static func starter() -> FarmState {
        var animals: [FarmAnimal: AnimalPen] = [:]
        for animal in GameBalance.farmStartAnimals {
            animals[animal] = AnimalPen()
        }
        return FarmState(fields: Array(repeating: FieldPlot(), count: GameBalance.farmStartFields), animals: animals)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fields = ((try? container.decodeIfPresent([FieldPlot].self, forKey: .fields)) ?? nil) ?? []
        // Never fewer fields than a new farm, never more than the most there can be.
        var plots = Array(fields.prefix(GameBalance.farmMaxFields))
        while plots.count < GameBalance.farmStartFields {
            plots.append(FieldPlot())
        }
        self.fields = plots
        var pens: [FarmAnimal: AnimalPen] = [:]
        if let raw = (try? container.decodeIfPresent([String: AnimalPen].self, forKey: .animals)) ?? nil {
            for (key, pen) in raw {
                if let animal = FarmAnimal(rawValue: key) { pens[animal] = pen }
            }
        }
        for animal in GameBalance.farmStartAnimals where pens[animal] == nil {
            pens[animal] = AnimalPen()
        }
        animals = pens
        harvests = max(0, (try? container.decodeIfPresent(Int.self, forKey: .harvests)) ?? 0)
    }
}

/// Whether the farm or the zoo can be bought.
enum ExpansionStatus: Equatable, Sendable {
    case needsLevel(Int)
    case available(cost: Int)
    case owned
}

enum PlotStage: Equatable, Sendable {
    case empty
    case growing(CropID, remaining: TimeInterval, progress: Double)
    case ready(CropID)
}

enum PenStage: Equatable, Sendable {
    case notOwned
    case hungry
    case busy(remaining: TimeInterval, progress: Double)
    case ready
}

/// What a harvest or collection gave: ingredients into the pantry, plus XP.
struct FarmHarvest: Equatable, Sendable {
    var ingredient: IngredientID
    var amount: Int
    var reward: Reward
}

extension GameState {

    var farmStatus: ExpansionStatus {
        if farm != nil { return .owned }
        if level < GameBalance.farmUnlockLevel { return .needsLevel(GameBalance.farmUnlockLevel) }
        return .available(cost: GameBalance.farmPrice)
    }

    /// Buys the farm (3 fields and the hens). Returns the reward, or nil if it can't be bought.
    mutating func buyFarm() -> Reward? {
        guard case .available(let cost) = farmStatus, spend(cost) else { return nil }
        farm = .starter()
        return GameBalance.farmPurchaseReward
    }

    // MARK: Fields

    func plotStage(_ index: Int, now: Date) -> PlotStage {
        guard let farm, farm.fields.indices.contains(index),
              let crop = farm.fields[index].crop, let plantedAt = farm.fields[index].plantedAt else { return .empty }
        let total = GameBalance.crop(crop).growTime
        let elapsed = max(0, now.timeIntervalSince(plantedAt))
        if elapsed >= total { return .ready(crop) }
        return .growing(crop, remaining: total - elapsed, progress: elapsed / total)
    }

    /// Sows a crop in an empty field (pays for the seeds).
    mutating func plant(_ crop: CropID, in index: Int, now: Date) -> Bool {
        guard farm?.fields.indices.contains(index) == true, plotStage(index, now: now) == .empty,
              spend(GameBalance.crop(crop).seedCost) else { return false }
        farm?.fields[index] = FieldPlot(crop: crop, plantedAt: now)
        return true
    }

    /// Harvests a ripe field into the pantry; the field is empty again.
    mutating func harvest(_ index: Int, now: Date) -> FarmHarvest? {
        guard case .ready(let crop) = plotStage(index, now: now) else { return nil }
        let economy = GameBalance.crop(crop)
        farm?.fields[index] = FieldPlot()
        farm?.harvests += 1
        ingredients[crop.product, default: 0] += economy.yield
        return FarmHarvest(ingredient: crop.product, amount: economy.yield, reward: Reward(xp: economy.xp))
    }

    var nextFieldPrice: Int? {
        guard let farm else { return nil }
        return GameBalance.fieldPrice(owned: farm.fields.count)
    }

    mutating func buyField() -> Bool {
        guard let price = nextFieldPrice, spend(price) else { return false }
        farm?.fields.append(FieldPlot())
        return true
    }

    // MARK: Animals

    func penStage(_ animal: FarmAnimal, now: Date) -> PenStage {
        guard let pen = farm?.animals[animal] else { return .notOwned }
        guard let fedAt = pen.fedAt else { return .hungry }
        let total = GameBalance.animal(animal).time
        let elapsed = max(0, now.timeIntervalSince(fedAt))
        if elapsed >= total { return .ready }
        return .busy(remaining: total - elapsed, progress: elapsed / total)
    }

    mutating func feed(_ animal: FarmAnimal, now: Date) -> Bool {
        guard penStage(animal, now: now) == .hungry, spend(GameBalance.animal(animal).feedCost) else { return false }
        farm?.animals[animal] = AnimalPen(fedAt: now)
        return true
    }

    /// Collects eggs, milk or honey into the pantry; the animal is hungry again.
    mutating func collect(_ animal: FarmAnimal, now: Date) -> FarmHarvest? {
        guard penStage(animal, now: now) == .ready else { return nil }
        let economy = GameBalance.animal(animal)
        farm?.animals[animal] = AnimalPen()
        farm?.harvests += 1
        ingredients[animal.product, default: 0] += economy.yield
        return FarmHarvest(ingredient: animal.product, amount: economy.yield, reward: Reward(xp: economy.xp))
    }

    mutating func buyAnimal(_ animal: FarmAnimal) -> Bool {
        guard farm != nil, farm?.animals[animal] == nil, spend(GameBalance.animal(animal).price) else { return false }
        farm?.animals[animal] = AnimalPen()
        return true
    }

    // MARK: Selling

    /// Sells every unit of an ingredient in the pantry. Returns the coins to pay (nil if there was none).
    mutating func sellAll(_ ingredient: IngredientID) -> Reward? {
        let amount = count(of: ingredient)
        guard amount > 0 else { return nil }
        ingredients[ingredient] = nil
        return Reward(coins: amount * GameBalance.sellPrice(of: ingredient))
    }
}
