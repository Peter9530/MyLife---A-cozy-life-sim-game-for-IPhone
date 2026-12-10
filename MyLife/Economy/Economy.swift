import Foundation

/// Something the player earns. Negative values are ignored when applied.
struct Reward: Codable, Equatable, Sendable {
    var coins: Int
    var xp: Int

    init(coins: Int = 0, xp: Int = 0) {
        self.coins = coins
        self.xp = xp
    }

    var isEmpty: Bool { coins <= 0 && xp <= 0 }

    static func + (lhs: Reward, rhs: Reward) -> Reward {
        Reward(coins: lhs.coins + rhs.coins, xp: lhs.xp + rhs.xp)
    }
}

struct LevelProgress: Equatable, Sendable {
    let level: Int
    let xpIntoLevel: Int
    let xpForNextLevel: Int
    let isMaxLevel: Bool

    /// 0...1 progress towards the next level.
    var fraction: Double {
        if isMaxLevel { return 1 }
        guard xpForNextLevel > 0 else { return 0 }
        return min(1, max(0, Double(xpIntoLevel) / Double(xpForNextLevel)))
    }
}

/// Pure functions that turn total XP into levels.
enum Progression {

    /// Total XP needed (from zero) to *be* at `level`.
    static func totalXP(toReach level: Int) -> Int {
        let target = min(max(level, 1), GameBalance.maxLevel)
        var sum = 0
        var current = 1
        while current < target {
            sum += GameBalance.xpToNextLevel(from: current)
            current += 1
        }
        return sum
    }

    static var maxTotalXP: Int { totalXP(toReach: GameBalance.maxLevel) }

    static func progress(forTotalXP xp: Int) -> LevelProgress {
        var level = 1
        var remaining = max(0, xp)
        while level < GameBalance.maxLevel {
            let needed = GameBalance.xpToNextLevel(from: level)
            if remaining < needed {
                return LevelProgress(level: level, xpIntoLevel: remaining, xpForNextLevel: needed, isMaxLevel: false)
            }
            remaining -= needed
            level += 1
        }
        return LevelProgress(level: GameBalance.maxLevel, xpIntoLevel: 0, xpForNextLevel: 0, isMaxLevel: true)
    }

    static func level(forTotalXP xp: Int) -> Int {
        progress(forTotalXP: xp).level
    }
}

struct EarnResult: Equatable, Sendable {
    let previousLevel: Int
    let newLevel: Int

    var didLevelUp: Bool { newLevel > previousLevel }
}

extension GameState {

    var level: Int { Progression.level(forTotalXP: totalXP) }

    /// Adds coins and XP (clamped to the caps) and reports level changes.
    @discardableResult
    mutating func apply(_ reward: Reward) -> EarnResult {
        let before = level
        coins = min(GameBalance.maxCoins, coins + max(0, reward.coins))
        totalXP = min(Progression.maxTotalXP, totalXP + max(0, reward.xp))
        return EarnResult(previousLevel: before, newLevel: level)
    }

    func canAfford(_ price: Int) -> Bool {
        price >= 0 && coins >= price
    }

    /// Removes coins if the player can afford it. Returns false (and changes nothing) otherwise.
    @discardableResult
    mutating func spend(_ price: Int) -> Bool {
        guard canAfford(price) else { return false }
        coins -= price
        return true
    }
}
