import Foundation

/// Something bought in the shop and used in recipes.
enum IngredientID: String, Codable, CaseIterable, Sendable, Identifiable, CodingKeyRepresentable {
    case flour, egg, milk, honey, tomato, cheese, apple, potato

    var id: String { rawValue }

    var displayName: LocalizedStringResource {
        switch self {
        case .flour: "Mel"
        case .egg: "Æg"
        case .milk: "Mælk"
        case .honey: "Honning"
        case .tomato: "Tomat"
        case .cheese: "Ost"
        case .apple: "Æble"
        case .potato: "Kartoffel"
        }
    }

    /// Placeholder icon (emoji) until real art exists.
    var emoji: String {
        switch self {
        case .flour: "🌾"
        case .egg: "🥚"
        case .milk: "🥛"
        case .honey: "🍯"
        case .tomato: "🍅"
        case .cheese: "🧀"
        case .apple: "🍎"
        case .potato: "🥔"
        }
    }
}

/// A dish the player can cook on the (repaired) stove.
enum RecipeID: String, Codable, CaseIterable, Sendable, Identifiable {
    case oatmeal, pancakes, tomatoSoup, pizza, applePie, bakedPotato, layerCake

    var id: String { rawValue }

    var displayName: LocalizedStringResource {
        switch self {
        case .oatmeal: "Havregrød"
        case .pancakes: "Pandekager"
        case .tomatoSoup: "Tomatsuppe"
        case .pizza: "Pizza"
        case .applePie: "Æbletærte"
        case .bakedPotato: "Bagt kartoffel"
        case .layerCake: "Lagkage"
        }
    }

    var emoji: String {
        switch self {
        case .oatmeal: "🥣"
        case .pancakes: "🥞"
        case .tomatoSoup: "🍲"
        case .pizza: "🍕"
        case .applePie: "🥧"
        case .bakedPotato: "🥔"
        case .layerCake: "🎂"
        }
    }

    /// The mini-game steps, in order.
    var steps: [CookingStep] {
        switch self {
        case .oatmeal: [.stir]
        case .pancakes: [.stir, .bake]
        case .tomatoSoup: [.chop(taps: 6), .stir]
        case .pizza: [.chop(taps: 6), .bake]
        case .applePie: [.chop(taps: 6), .stir, .bake]
        case .bakedPotato: [.chop(taps: 5), .bake]
        case .layerCake: [.stir, .bake, .stir]
        }
    }
}

/// One step of the cooking mini-game.
enum CookingStep: Equatable, Sendable {
    /// Tap the button this many times. Always counts as perfect.
    case chop(taps: Int)
    /// Stop the spoon in the middle of the bar.
    case stir
    /// Take it off the heat when the marker is in the middle (faster than stirring).
    case bake

    var isTiming: Bool {
        switch self {
        case .chop: false
        case .stir, .bake: true
        }
    }
}

enum StepGrade: Equatable, Sendable {
    case perfect, good, miss

    var points: Int {
        switch self {
        case .perfect: 2
        case .good: 1
        case .miss: 0
        }
    }
}

/// The moving marker in the timing steps. Pure functions, so the mini-game can be tested.
enum CookingTiming {

    /// Seconds for the marker to go across and back.
    static func period(for step: CookingStep) -> TimeInterval {
        switch step {
        case .bake: GameBalance.bakePeriod
        case .stir, .chop: GameBalance.stirPeriod
        }
    }

    /// Marker position 0...1, starting at 0 and bouncing back and forth.
    static func position(elapsed: TimeInterval, period: TimeInterval) -> Double {
        guard period > 0 else { return 0 }
        let cycle = (max(0, elapsed) / period).truncatingRemainder(dividingBy: 1)
        return cycle < 0.5 ? cycle * 2 : 2 - cycle * 2
    }

    static func grade(position: Double) -> StepGrade {
        let distance = abs(position - 0.5)
        if distance <= GameBalance.perfectZone { return .perfect }
        if distance <= GameBalance.goodZone { return .good }
        return .miss
    }
}

/// Whether a recipe can be cooked right now.
enum CookStatus: Equatable, Sendable {
    /// The stove must be repaired first.
    case needsStove
    case locked(level: Int)
    /// Ingredients still needed (ingredient → how many more).
    case missing([IngredientID: Int])
    case ready
}

extension GameState {

    /// The kitchen (cooking and the shop) opens once the stove is repaired.
    var kitchenIsOpen: Bool { stage(of: .stove) == .repaired }

    func count(of ingredient: IngredientID) -> Int {
        ingredients[ingredient] ?? 0
    }

    func missingIngredients(for recipe: RecipeID) -> [IngredientID: Int] {
        var missing: [IngredientID: Int] = [:]
        for (ingredient, needed) in GameBalance.recipe(recipe).ingredients {
            let short = needed - count(of: ingredient)
            if short > 0 { missing[ingredient] = short }
        }
        return missing
    }

    /// Coins needed to buy what's missing for a recipe.
    func priceOfMissing(for recipe: RecipeID) -> Int {
        missingIngredients(for: recipe).reduce(0) { $0 + GameBalance.price(of: $1.key) * $1.value }
    }

    func cookStatus(for recipe: RecipeID) -> CookStatus {
        guard kitchenIsOpen else { return .needsStove }
        let level = GameBalance.recipe(recipe).level
        if self.level < level { return .locked(level: level) }
        let missing = missingIngredients(for: recipe)
        return missing.isEmpty ? .ready : .missing(missing)
    }

    /// Buys ingredients. Returns false (and changes nothing) if the player can't afford them.
    @discardableResult
    mutating func buy(_ ingredient: IngredientID, count: Int = 1) -> Bool {
        guard count > 0, kitchenIsOpen, spend(GameBalance.price(of: ingredient) * count) else { return false }
        ingredients[ingredient, default: 0] += count
        return true
    }

    /// Buys exactly what a recipe is missing, all or nothing.
    @discardableResult
    mutating func buyMissing(for recipe: RecipeID) -> Bool {
        let missing = missingIngredients(for: recipe)
        guard !missing.isEmpty else { return true }
        guard kitchenIsOpen, spend(priceOfMissing(for: recipe)) else { return false }
        for (ingredient, amount) in missing {
            ingredients[ingredient, default: 0] += amount
        }
        return true
    }

    /// Uses up the ingredients and returns what the dish sells for, or nil if it can't be cooked.
    mutating func cook(_ recipe: RecipeID, stars: Int) -> Reward? {
        guard cookStatus(for: recipe) == .ready else { return nil }
        for (ingredient, needed) in GameBalance.recipe(recipe).ingredients {
            let left = count(of: ingredient) - needed
            ingredients[ingredient] = left > 0 ? left : nil
        }
        flags.insert(.cookedFirstDish)
        dishesCooked += 1
        return GameBalance.dishReward(recipe, stars: stars)
    }
}
