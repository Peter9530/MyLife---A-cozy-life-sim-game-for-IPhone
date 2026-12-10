import Foundation
import Testing
@testable import MyLife

struct JobTests {

    private func state(level: Int, nailShifts: Int = 0) -> GameState {
        var state = GameState.newGame()
        state.totalXP = Progression.totalXP(toReach: level)
        if nailShifts > 0 { state.jobShifts[.nails] = nailShifts }
        return state
    }

    private func finished(_ shift: JobShift, stars: Int) -> JobShift {
        var shift = shift
        shift.stars = Array(repeating: stars, count: shift.customers.count)
        return shift
    }

    // MARK: - Unlocking

    @Test func jobsOpenWithLevelAndTheNailSalon() {
        let beginner = state(level: 1)
        #expect(beginner.jobStatus(.nails) == .needsLevel(GameBalance.jobUnlockLevel(.nails)))

        let level2 = state(level: 2)
        #expect(level2.jobStatus(.nails) == .available)
        #expect(level2.jobStatus(.makeup) == .needsJob(.nails, level: 3))

        let skilled = state(level: 2, nailShifts: GameBalance.jobLevelThresholds[1])
        #expect(skilled.jobLevel(.nails) == 3)
        #expect(skilled.jobStatus(.makeup) == .available)
    }

    @Test func jobLevelsFollowTheThresholds() {
        #expect(GameBalance.jobLevel(shifts: 0) == 1)
        #expect(GameBalance.jobLevel(shifts: GameBalance.jobLevelThresholds[0]) == 2)
        #expect(GameBalance.jobLevel(shifts: 1_000) == GameBalance.maxJobLevel)
        #expect(GameBalance.shiftsToNextJobLevel(shifts: 0) == GameBalance.jobLevelThresholds[0])
        #expect(GameBalance.shiftsToNextJobLevel(shifts: 1_000) == nil)
    }

    @Test func theNailSalonIsAnnouncedOnLevelUp() {
        #expect(GameBalance.unlocks(atLevel: 2).contains { $0.icon == JobID.nails.icon })
        #expect(!GameBalance.unlocks(atLevel: 2).contains { $0.icon == JobID.makeup.icon })
    }

    // MARK: - Shifts

    @Test func lockedJobsHaveNoShifts() {
        var generator = SeededGenerator(seed: 3)
        #expect(state(level: 1).makeShift(.nails, using: &generator) == nil)
        #expect(state(level: 5).makeShift(.makeup, using: &generator) == nil)
    }

    @Test func customersOnlyWishForWhatThePlayerHasLearned() {
        for seed in UInt64(0)..<40 {
            var generator = SeededGenerator(seed: seed)
            let beginner = state(level: 2)
            guard let shift = beginner.makeShift(.nails, using: &generator) else {
                Issue.record("No shift")
                return
            }
            #expect(shift.customers.count == GameBalance.customersPerShift)
            #expect(Set(shift.customers.map(\.guest)).count == shift.customers.count)
            let colors = Set(beginner.colors(in: .nails))
            let arts = Set(beginner.arts(in: .nails))
            for customer in shift.customers {
                guard case .nails(let wish) = customer.order else {
                    Issue.record("Wrong order type")
                    continue
                }
                #expect(wish.colors.allSatisfy { $0 != nil && colors.contains($0!) })
                #expect(wish.arts.allSatisfy { $0 == nil || arts.contains($0!) })
            }

            let makeupArtist = state(level: 2, nailShifts: GameBalance.jobLevelThresholds[1])
            guard let makeup = makeupArtist.makeShift(.makeup, using: &generator) else {
                Issue.record("No makeup shift")
                return
            }
            for customer in makeup.customers {
                guard case .makeup(let wish) = customer.order else {
                    Issue.record("Wrong order type")
                    continue
                }
                #expect(wish.sticker == nil || wish.sticker?.isSticker == true)
                #expect(wish.eyes.map { GameBalance.colorJobLevel($0) == 1 } ?? false)
            }
        }
    }

    @Test func unfinishedShiftsPayNothing() {
        var player = state(level: 2)
        var generator = SeededGenerator(seed: 9)
        guard let shift = player.makeShift(.nails, using: &generator) else {
            Issue.record("No shift")
            return
        }
        let outcome = player.finishShift(shift)
        #expect(outcome == nil)
        #expect(player.jobShifts.isEmpty)
    }

    @Test func aFinishedShiftPaysEveryCustomerAndTheBonus() {
        var player = state(level: 2)
        var generator = SeededGenerator(seed: 11)
        guard let shift = player.makeShift(.nails, using: &generator) else {
            Issue.record("No shift")
            return
        }
        var done = shift
        done.stars = [3, 2, 1]
        let outcome = player.finishShift(done)
        let expected = GameBalance.shiftBonus(.nails, jobLevel: 1)
            + GameBalance.customerPay(.nails, jobLevel: 1, stars: 3)
            + GameBalance.customerPay(.nails, jobLevel: 1, stars: 2)
            + GameBalance.customerPay(.nails, jobLevel: 1, stars: 1)
        #expect(outcome == ShiftOutcome(reward: expected, newJobLevel: nil, unlockedJob: nil))
        #expect(player.shifts(in: .nails) == 1)
    }

    @Test func shiftsRaiseTheJobLevelAndOpenMakeup() {
        var player = state(level: 2, nailShifts: GameBalance.jobLevelThresholds[0] - 1)
        var generator = SeededGenerator(seed: 5)
        guard let first = player.makeShift(.nails, using: &generator) else {
            Issue.record("No shift")
            return
        }
        let levelUp = player.finishShift(finished(first, stars: 2))
        #expect(levelUp?.newJobLevel == 2)
        #expect(levelUp?.unlockedJob == nil)

        player.jobShifts[.nails] = GameBalance.jobLevelThresholds[1] - 1
        guard let second = player.makeShift(.nails, using: &generator) else {
            Issue.record("No shift")
            return
        }
        let unlock = player.finishShift(finished(second, stars: 2))
        #expect(unlock?.newJobLevel == 3)
        #expect(unlock?.unlockedJob == .makeup)
        #expect(player.jobStatus(.makeup) == .available)
    }

    @Test func payGrowsWithStarsLevelAndJob() {
        for job in JobID.allCases {
            for level in 1...GameBalance.maxJobLevel {
                let one = GameBalance.customerPay(job, jobLevel: level, stars: 1)
                let two = GameBalance.customerPay(job, jobLevel: level, stars: 2)
                let three = GameBalance.customerPay(job, jobLevel: level, stars: 3)
                #expect(one.coins < two.coins && two.coins < three.coins)
                if level > 1 {
                    #expect(GameBalance.customerPay(job, jobLevel: level - 1, stars: 2).coins < two.coins)
                }
            }
        }
        #expect(GameBalance.customerPay(.makeup, jobLevel: 1, stars: 2).coins > GameBalance.customerPay(.nails, jobLevel: 1, stars: 2).coins)
    }

    @Test func everyColourAndArtIsLearnedByTheTopLevel() {
        let master = state(level: 2, nailShifts: 1_000)
        #expect(master.colors(in: .nails) == BeautyColor.allCases)
        #expect(master.arts(in: .nails) == NailArt.allCases)
        let makeupArts = master.arts(in: .makeup)
        #expect(makeupArts.allSatisfy { $0.isSticker })
        #expect(state(level: 2).colors(in: .nails).count >= 3)
    }

    // MARK: - Scoring

    @Test func aPerfectNailCopyGetsThreeStars() {
        let wish = NailDesign.wish(color: .mint, art: .dots, placement: .accent)
        let score = JobScoring.points(wish, wish: wish)
        #expect(score.points == score.max)
        #expect(JobScoring.stars(points: score.points, max: score.max) == 3)
        #expect(wish.arts.compactMap { $0 }.count == 1)
        #expect(wish.arts[3] == .dots)
    }

    @Test func nailScoresCountEachNail() {
        let wish = NailDesign.wish(color: .coral, art: nil, placement: .all)
        var copy = wish
        copy.colors[0] = .sky
        let oneOff = JobScoring.points(copy, wish: wish)
        #expect(oneOff.points == oneOff.max - 1)
        #expect(JobScoring.stars(points: oneOff.points, max: oneOff.max) == 2)

        let bare = JobScoring.points(NailDesign(), wish: wish)
        #expect(bare.points == NailDesign.nailCount)
        #expect(JobScoring.stars(points: bare.points, max: bare.max) == 1)
    }

    @Test func makeupScoresWeighEyesAndLips() {
        let wish = MakeupLook(eyes: .lavender, lips: .rose, blush: true, sticker: .heart)
        #expect(JobScoring.points(wish, wish: wish).points == 6)

        var wrongLips = wish
        wrongLips.lips = .coral
        let lips = JobScoring.points(wrongLips, wish: wish)
        #expect(JobScoring.stars(points: lips.points, max: lips.max) == 2)

        let nothing = JobScoring.points(MakeupLook(), wish: wish)
        #expect(nothing.points == 0)
        #expect(JobScoring.stars(points: nothing.points, max: nothing.max) == 1)
    }

    // MARK: - Tools

    @Test func nailToolsPaintDecorateAndErase() {
        var design = NailDesign()
        design = design.applying(.color(.gold), toNail: 2)
        design = design.applying(.art(.star), toNail: 2)
        #expect(design.colors[2] == .gold)
        #expect(design.arts[2] == .star)

        let toggled = design.applying(.art(.star), toNail: 2)
        #expect(toggled.arts[2] == nil)

        design = design.applying(.eraser, toNail: 2)
        #expect(design.arts[2] == nil)
        #expect(design.colors[2] == .gold)
        design = design.applying(.eraser, toNail: 2)
        #expect(design.colors[2] == nil)

        #expect(design.applying(.color(.mint), toNail: 9) == design)
    }

    @Test func makeupToolsWorkOnTheirZones() {
        var look = MakeupLook()
        look = look.applying(.color(.sky), to: .eyes)
        look = look.applying(.color(.coral), to: .lips)
        look = look.applying(.blush, to: .cheeks)
        look = look.applying(.art(.heart), to: .cheeks)
        #expect(look == MakeupLook(eyes: .sky, lips: .coral, blush: true, sticker: .heart))

        // Colours don't go on cheeks, and only heart/star work as stickers.
        #expect(look.applying(.color(.mint), to: .cheeks) == look)
        #expect(look.applying(.art(.dots), to: .cheeks) == look)

        look = look.applying(.eraser, to: .cheeks)
        #expect(look.sticker == nil && look.blush)
        look = look.applying(.eraser, to: .cheeks)
        #expect(!look.blush)
        look = look.applying(.eraser, to: .eyes)
        #expect(look.eyes == nil)
    }

    // MARK: - Store

    @Test @MainActor func aShiftFromStartToPay() {
        let store = GameStore(saveService: nil)
        store.startShift(.nails)
        #expect(store.activeShift == nil)

        store.claimWelcomeGift(from: nil)
        store.enterPlace(.nailSalon)
        store.startShift(.nails)
        guard let shift = store.activeShift else {
            Issue.record("No shift started")
            return
        }
        #expect(shift.job == .nails)

        store.finishCustomer(stars: 3)
        store.finishCustomer(stars: 2)
        store.finishCustomer(stars: 5)
        store.finishCustomer(stars: 3)
        #expect(store.activeShift?.stars == [3, 2, 3])
        #expect(store.activeShift?.isFinished == true)

        let coinsBefore = store.state.coins
        store.collectShiftPay(from: nil)
        let expected = GameBalance.shiftBonus(.nails, jobLevel: 1)
            + GameBalance.customerPay(.nails, jobLevel: 1, stars: 3)
            + GameBalance.customerPay(.nails, jobLevel: 1, stars: 2)
            + GameBalance.customerPay(.nails, jobLevel: 1, stars: 3)
        #expect(store.state.coins == coinsBefore + expected.coins)
        #expect(store.activeShift == nil)
        #expect(store.state.shifts(in: .nails) == 1)
    }

    @Test @MainActor func quittingAShiftEarnsNothing() {
        let store = GameStore(saveService: nil)
        store.claimWelcomeGift(from: nil)
        store.startShift(.nails)
        store.finishCustomer(stars: 3)
        let coinsBefore = store.state.coins
        store.quitShift()
        store.collectShiftPay(from: nil)
        #expect(store.activeShift == nil)
        #expect(store.state.coins == coinsBefore)
        #expect(store.state.jobShifts.isEmpty)
    }
}
