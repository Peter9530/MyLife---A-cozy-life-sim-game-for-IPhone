import CoreGraphics
import Foundation
import Testing
@testable import MyLife

struct TownTests {

    private func state(level: Int, coins: Int = 1_000) -> GameState {
        var state = GameState.newGame()
        state.totalXP = Progression.totalXP(toReach: level)
        state.coins = coins
        return state
    }

    // MARK: - Map

    @Test func everyPlaceHasItsOwnDoorOnAStreet() {
        let doors = TownPlace.allCases.map { TownLayout.door(of: $0) }
        #expect(Set(doors.map { "\($0.x),\($0.y)" }).count == doors.count)
        for door in doors {
            #expect(TownLayout.streetYs.contains(door.y))
            #expect(door.x > TownLayout.streetMinX && door.x < TownLayout.streetMaxX)
        }
    }

    @Test func routesFollowTheRoads() {
        let sameStreet = TownLayout.route(from: .home, to: .market)
        #expect(sameStreet == [TownLayout.door(of: .home), TownLayout.door(of: .market)])

        let across = TownLayout.route(from: .home, to: .zoo)
        #expect(across.count == 4)
        #expect(across[1].x == TownLayout.mainRoadX && across[2].x == TownLayout.mainRoadX)
        // Every leg is straight (horizontal or vertical).
        for (from, to) in zip(across, across.dropFirst()) {
            #expect(from.x == to.x || from.y == to.y)
        }

        #expect(TownLayout.route(from: .garage, to: .garage).count == 1)
        #expect(TownLayout.driveDuration(for: [TownLayout.door(of: .garage)]) == 0)
        #expect(TownLayout.driveDuration(for: across) > TownLayout.driveDuration(for: sameStreet))
    }

    @Test func theCarMovesAlongTheRoute() {
        let route = TownLayout.route(from: .home, to: .farm)
        let start = TownLayout.pose(on: route, progress: 0)
        let end = TownLayout.pose(on: route, progress: 1)
        let beyond = TownLayout.pose(on: route, progress: 3)
        #expect(start.point == route[0])
        #expect(end.point == route[route.count - 1])
        #expect(beyond.point == end.point)

        // First leg drives right along the street towards the main road.
        let early = TownLayout.pose(on: route, progress: 0.01)
        #expect(early.point.x > start.point.x)
        #expect(abs(early.angle) < 0.001)
    }

    @Test func placesOpenAsTheGameGoesOn() {
        let beginner = state(level: 1)
        #expect(beginner.placeStatus(.home) == .open)
        #expect(beginner.placeStatus(.market) == .open)
        #expect(beginner.placeStatus(.garage) == .open)
        #expect(beginner.placeStatus(.nailSalon) == .needsLevel(GameBalance.jobUnlockLevel(.nails)))
        #expect(beginner.placeStatus(.makeupStudio) == .needsLevel(GameBalance.jobUnlockLevel(.makeup)))
        #expect(beginner.placeStatus(.friends) == .needsLevel(GameBalance.friendsUnlockLevel))
        #expect(beginner.placeStatus(.farm) == .needsLevel(GameBalance.farmUnlockLevel))
        #expect(beginner.placeStatus(.zoo) == .needsLevel(GameBalance.zooUnlockLevel))
        #expect(state(level: GameBalance.friendsUnlockLevel).placeStatus(.friends) == .open)
        // The farm opens at its level even before it's bought (the visit offers to buy it).
        #expect(state(level: GameBalance.farmUnlockLevel, coins: 0).placeStatus(.farm) == .open)
        #expect(state(level: GameBalance.zooUnlockLevel, coins: 0).placeStatus(.zoo) == .open)

        var worker = state(level: 2)
        #expect(worker.placeStatus(.nailSalon) == .open)
        #expect(worker.placeStatus(.makeupStudio) == .needsJob(.nails, level: 3))
        worker.jobShifts[.nails] = GameBalance.jobLevelThresholds[1]
        #expect(worker.placeStatus(.makeupStudio) == .open)
    }

    // MARK: - Garage

    @Test func theCarStartsRed() {
        let fresh = GameState.newGame()
        #expect(fresh.carPaint == .red)
        #expect(fresh.ownedCarPaints == [.red])
        #expect(fresh.carPaintStatus(.red) == .selected)
        #expect(fresh.carPaintStatus(.blue) == .available(cost: GameBalance.carPaintPrice(.blue)))
        #expect(fresh.carPaintStatus(.gold) == .needsLevel(GameBalance.carPaintLevel(.gold)))
    }

    @Test func buyingPaintSpendsCoinsAndPaintsTheCar() {
        var player = state(level: 3, coins: 500)
        let reward = player.buyCarPaint(.green)
        #expect(reward == Reward(xp: GameBalance.carPaintXP(.green)))
        #expect(player.coins == 500 - GameBalance.carPaintPrice(.green))
        #expect(player.carPaint == .green)
        #expect(player.carPaintStatus(.red) == .owned)

        let again = player.buyCarPaint(.green)
        #expect(again == nil)

        let switched = player.selectCarPaint(.red)
        #expect(switched)
        #expect(player.carPaint == .red)
        let notOwned = player.selectCarPaint(.purple)
        #expect(!notOwned)
        #expect(player.carPaint == .red)
    }

    @Test func paintNeedsCoinsAndLevel() {
        var poor = state(level: 1, coins: GameBalance.carPaintPrice(.blue) - 1)
        let tooPoor = poor.buyCarPaint(.blue)
        #expect(tooPoor == nil)
        var low = state(level: 1)
        let tooLow = low.buyCarPaint(.gold)
        #expect(tooLow == nil)
        #expect(low.ownedCarPaints == [.red])
    }

    @Test func paintPricesAndLevelsRiseTogether() {
        let paints = CarPaint.allCases
        for (cheaper, dearer) in zip(paints, paints.dropFirst()) {
            #expect(GameBalance.carPaintPrice(cheaper) < GameBalance.carPaintPrice(dearer))
            #expect(GameBalance.carPaintLevel(cheaper) <= GameBalance.carPaintLevel(dearer))
        }
        #expect(GameBalance.carPaintPrice(.red) == 0)
    }

    // MARK: - Store

    @Test @MainActor func drivingToTownAndBackHome() {
        let store = GameStore(saveService: nil)
        store.openTown()
        #expect(store.showsTown)
        store.enterPlace(.home)
        #expect(!store.showsTown)
    }

    @Test @MainActor func placesOpenTheRightThing() {
        let store = GameStore(saveService: nil)
        store.openTown()

        store.enterPlace(.nailSalon)
        #expect(store.popup == nil)
        #expect(store.toast != nil)

        store.enterPlace(.garage)
        #expect(store.popup == .garage)
        store.dismissPopup()

        store.enterPlace(.market)
        #expect(store.popup == nil)

        store.enterPlace(.zoo)
        #expect(store.popup == nil)

        store.claimWelcomeGift(from: nil)
        while store.popup != nil { store.dismissPopup() }
        store.enterPlace(.nailSalon)
        #expect(store.popup == .jobPlace(.nails))
    }

    @Test @MainActor func theGarageSellsPaint() {
        let store = GameStore(saveService: nil)
        let coinsBefore = store.state.coins
        store.buyCarPaint(.blue, from: nil)
        #expect(store.state.carPaint == .blue)
        #expect(store.state.coins == coinsBefore - GameBalance.carPaintPrice(.blue))
        #expect(store.displayedCoins == store.state.coins)
        store.selectCarPaint(.red)
        #expect(store.state.carPaint == .red)
    }
}
