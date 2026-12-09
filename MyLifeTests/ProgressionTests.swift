import Testing
@testable import MyLife

struct ProgressionTests {

    @Test func newPlayerIsLevelOne() {
        #expect(Progression.level(forTotalXP: 0) == 1)
        #expect(GameState.newGame().level == 1)
    }

    @Test func xpCurveStrictlyIncreases() {
        for level in 1..<(GameBalance.maxLevel - 1) {
            #expect(GameBalance.xpToNextLevel(from: level + 1) > GameBalance.xpToNextLevel(from: level))
        }
    }

    @Test func xpCurveStartsGently() {
        #expect(GameBalance.xpToNextLevel(from: 1) <= 50)
    }

    @Test func levelBoundariesAreExact() {
        for level in 2...GameBalance.maxLevel {
            let threshold = Progression.totalXP(toReach: level)
            #expect(Progression.level(forTotalXP: threshold) == level)
            #expect(Progression.level(forTotalXP: threshold - 1) == level - 1)
        }
    }

    @Test func progressFractionStaysInRange() {
        for xp in stride(from: 0, through: 5_000, by: 37) {
            let progress = Progression.progress(forTotalXP: xp)
            #expect(progress.fraction >= 0 && progress.fraction <= 1)
            #expect(progress.xpIntoLevel < progress.xpForNextLevel || progress.isMaxLevel)
        }
    }

    @Test func levelIsCappedAtMax() {
        let progress = Progression.progress(forTotalXP: Int.max / 2)
        #expect(progress.level == GameBalance.maxLevel)
        #expect(progress.isMaxLevel)
        #expect(progress.fraction == 1)
    }

    @Test func negativeXPIsTreatedAsZero() {
        #expect(Progression.level(forTotalXP: -100) == 1)
    }

    @Test func roomUnlockLevelsFollowTheDesignedOrder() {
        #expect(RoomID.livingRoom.unlockLevel == 1)
        #expect(RoomID.kitchen.unlockLevel == 1)
        #expect(RoomID.bathroom.unlockLevel < RoomID.bedroom.unlockLevel)
        #expect(RoomID.bedroom.unlockLevel < RoomID.garden.unlockLevel)
        #expect(GameBalance.farmUnlockLevel < GameBalance.zooUnlockLevel)
    }

    @Test func levelUpAnnouncesNewRooms() {
        let unlocks = GameBalance.unlocks(atLevel: RoomID.bathroom.unlockLevel)
        #expect(unlocks.contains { $0.icon == RoomID.bathroom.icon })
        #expect(GameBalance.unlocks(atLevel: 1).isEmpty)
    }
}
