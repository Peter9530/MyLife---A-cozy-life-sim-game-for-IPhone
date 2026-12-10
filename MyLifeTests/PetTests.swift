import Foundation
import Testing
@testable import MyLife

struct PetTests {

    // MARK: - Rules

    @Test func newGameHasNoPets() {
        let state = GameState.newGame()
        #expect(state.pets.isEmpty)
        #expect(state.needsFirstPet)
    }

    @Test func theFirstPetCanOnlyBeChosenOnce() {
        var state = GameState.newGame()
        let first = state.adoptFirstPet(.rabbit)
        let second = state.adoptFirstPet(.dog)
        #expect(first)
        #expect(!second)
        #expect(state.pets == [.rabbit])
    }

    @Test func noPetsMoveInBeforeTheFirstIsChosen() {
        var state = GameState.newGame()
        state.unlockedRooms.insert(.bathroom)
        let arrived = state.welcomeNewPets()
        #expect(arrived.isEmpty)
        #expect(state.pets.isEmpty)
    }

    @Test func everyOpenedRoomBringsOneMorePet() {
        var state = GameState.newGame()
        state.adoptFirstPet(.dog)
        #expect(state.welcomeNewPets().isEmpty)

        state.unlockedRooms.insert(.bathroom)
        let first = state.welcomeNewPets()
        #expect(first == [.cat])

        state.unlockedRooms.formUnion([.bedroom, .garden])
        let rest = state.welcomeNewPets()
        #expect(rest == [.rabbit, .guineaPig])
        #expect(Set(state.pets) == Set(PetKind.allCases))
        #expect(state.welcomeNewPets().isEmpty)
    }

    @Test func thereIsAPetForEveryRoomThatOpens() {
        let capacity = GameBalance.petCapacity(unlockedRooms: Set(RoomID.allCases))
        #expect(capacity == PetKind.allCases.count)
        #expect(GameBalance.petCapacity(unlockedRooms: GameBalance.startingRooms) == 1)
    }

    // MARK: - Store

    @Test @MainActor func theWelcomeGiftIsFollowedByChoosingAPet() {
        let store = GameStore(saveService: nil)
        store.claimWelcomeGift(from: nil)
        #expect(store.popup == .levelUp(level: 2))
        store.dismissPopup()
        #expect(store.popup == .choosePet)
        #expect(store.nextGoal.icon == "pawprint.fill")

        store.choosePet(.guineaPig)
        #expect(store.state.pets == [.guineaPig])
        #expect(store.popup == nil)
        #expect(store.houseSnapshot.pets == [.guineaPig])
    }

    @Test @MainActor func openingARoomWelcomesANewPet() {
        let store = GameStore(saveService: nil)
        store.claimWelcomeGift(from: nil)
        store.choosePet(.cat)
        for room in GameBalance.startingRooms.sorted(by: { $0.rawValue < $1.rawValue }) {
            for object in HouseObjectID.objects(in: room) {
                for _ in 0..<GameBalance.scrubsToClean {
                    store.tapObject(object, at: nil)
                }
            }
        }
        for room in GameBalance.startingRooms {
            for object in HouseObjectID.objects(in: room) {
                store.repair(object)
            }
        }
        drainPopups(store)

        store.unlockRoom(.bathroom)
        #expect(store.state.unlockedRooms.contains(.bathroom))
        #expect(store.state.pets == [.cat, .dog])
        #expect(drainPopups(store).contains(.petArrived(.dog)))
    }

    @Test @MainActor func pettingIsFree() {
        let store = GameStore(saveService: nil)
        store.choosePet(.dog)
        let before = store.state
        store.handle(.tappedPet(.dog))
        #expect(store.state == before)
        #expect(store.toast != nil)
    }

    @discardableResult
    @MainActor private func drainPopups(_ store: GameStore) -> [PopupKind] {
        var seen: [PopupKind] = []
        while let popup = store.popup {
            seen.append(popup)
            store.dismissPopup()
        }
        return seen
    }
}
