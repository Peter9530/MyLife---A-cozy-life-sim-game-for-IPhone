import Foundation
import SwiftData
import Testing
@testable import MyLife

@MainActor
struct SaveLoadTests {
    let container: ModelContainer
    let service: SaveService

    init() {
        container = PersistenceController.makeContainer(inMemory: true)
        service = SaveService(context: container.mainContext)
    }

    private func sampleState() -> GameState {
        var state = GameState.newGame(now: Date(timeIntervalSinceReferenceDate: 1_000))
        state.coins = 4_321
        state.totalXP = 777
        state.unlockedRooms.insert(.bathroom)
        state.cleanedObjects = [.sofa, .rug, .bathtub]
        state.repairedObjects = [.sofa]
        state.completedRooms = [.kitchen]
        state.pets = [.dog, .cat]
        state.ingredients = [.flour: 2, .honey: 1]
        state.ownedDecor = [.plant, .herbs]
        state.guests = [GuestVisit(guest: .freja, wish: .pizza), GuestVisit(guest: .karl, wish: .pancakes)]
        state.friendship = [.freja: 3, .anna: 1]
        state.jobShifts = [.nails: 6, .makeup: 1]
        state.ownedCarPaints = [.red, .green]
        state.carPaint = .green
        state.friends = [.sofie: FriendProgress(hearts: 4, lastChoreDay: 9_000, lastGiftDay: nil)]
        state.dailyTasks = DailyTasks(day: 9_000, tasks: [DailyTask(kind: .cook, target: 2, progress: 1, claimed: false),
                                                          DailyTask(kind: .drive, target: 1, progress: 1, claimed: true)])
        state.achievementSteps = [.renovateRooms: 1]
        state.dishesCooked = 12
        state.farm = FarmState(fields: [FieldPlot(crop: .apple, plantedAt: Date(timeIntervalSinceReferenceDate: 1_500)),
                                        FieldPlot(), FieldPlot(), FieldPlot()],
                               animals: [.hens: AnimalPen(fedAt: Date(timeIntervalSinceReferenceDate: 1_600)), .cow: AnimalPen()],
                               harvests: 7)
        state.zoo = ZooState(enclosures: [.penguins: Enclosure(collectedAt: Date(timeIntervalSinceReferenceDate: 1_700),
                                                               fedAt: Date(timeIntervalSinceReferenceDate: 1_800)),
                                          .lions: Enclosure(collectedAt: Date(timeIntervalSinceReferenceDate: 1_900))],
                             ticketCoins: 345)
        state.flags.insert(.welcomeGiftClaimed)
        state.flags.insert(.cookedFirstDish)
        state.settings.musicOn = false
        state.lastPlayedAt = Date(timeIntervalSinceReferenceDate: 2_000)
        return state
    }

    @Test func loadingWithoutASaveReturnsNil() {
        #expect(service.load() == nil)
    }

    @Test func saveThenLoadRoundTrips() {
        let state = sampleState()
        #expect(service.save(state))
        #expect(service.load() == state)
    }

    @Test func savingTwiceKeepsOneSlot() throws {
        var state = sampleState()
        service.save(state)
        state.coins = 1
        service.save(state)
        let count = try container.mainContext.fetchCount(FetchDescriptor<SaveSlot>())
        #expect(count == 1)
        #expect(service.load()?.coins == 1)
    }

    @Test func unreadableSaveReturnsNilAndIsBackedUp() throws {
        let garbage = Data("not json".utf8)
        container.mainContext.insert(SaveSlot(slotID: SaveService.mainSlotID, schemaVersion: 1, updatedAt: .now, payload: garbage))
        try container.mainContext.save()
        #expect(service.load() == nil)
        let count = try container.mainContext.fetchCount(FetchDescriptor<SaveSlot>())
        #expect(count == 2)
    }

    @Test func oldSavesWithMissingFieldsGetDefaults() throws {
        let json = Data(#"{"coins": 42, "flags": ["welcomeGiftClaimed", "someFutureFlag"]}"#.utf8)
        let state = try JSONDecoder().decode(GameState.self, from: json)
        #expect(state.coins == 42)
        #expect(state.totalXP == 0)
        #expect(state.unlockedRooms == GameBalance.startingRooms)
        #expect(state.flags == [.welcomeGiftClaimed])
        #expect(state.settings == GameSettings())
        #expect(state.cleanedObjects.isEmpty)
        #expect(state.repairedObjects.isEmpty)
        #expect(state.completedRooms.isEmpty)
        #expect(state.pets.isEmpty)
        #expect(state.ingredients.isEmpty)
        #expect(state.ownedDecor.isEmpty)
        #expect(state.guests.isEmpty)
        #expect(state.friendship.isEmpty)
        #expect(state.jobShifts.isEmpty)
        #expect(state.carPaint == .red)
        #expect(state.ownedCarPaints == [.red])
        #expect(state.friends.isEmpty)
        #expect(state.dailyTasks == nil)
        #expect(state.achievementSteps.isEmpty)
        #expect(state.dishesCooked == 0)
        #expect(state.farm == nil)
        #expect(state.zoo == nil)
    }

    @Test func aDamagedZooIsRepairedNotLost() throws {
        let json = Data(#"{"zoo": {"enclosures": {"unicorns": {}, "lions": {"fedAt": 30}, "zebras": {"collectedAt": 40, "fedAt": "soon"}}, "ticketCoins": -5}}"#.utf8)
        let state = try JSONDecoder().decode(GameState.self, from: json)
        let zoo = try #require(state.zoo)
        #expect(zoo.enclosures.count == 3)
        #expect(zoo.enclosures[.lions] == Enclosure(collectedAt: .distantPast, fedAt: Date(timeIntervalSinceReferenceDate: 30)))
        #expect(zoo.enclosures[.zebras] == Enclosure(collectedAt: Date(timeIntervalSinceReferenceDate: 40)))
        // The penguins came with the zoo, so they're never lost.
        #expect(zoo.enclosures[.penguins] == Enclosure(collectedAt: .distantPast))
        #expect(zoo.ticketCoins == 0)
    }

    @Test func aDamagedFarmIsRepairedNotLost() throws {
        let json = Data(#"{"farm": {"fields": [{"crop": "banana", "plantedAt": 10}, {"crop": "apple", "plantedAt": 20}], "animals": {"dragon": {}, "cow": {"fedAt": 30}}, "harvests": 4}}"#.utf8)
        let state = try JSONDecoder().decode(GameState.self, from: json)
        let farm = try #require(state.farm)
        #expect(farm.fields.count == GameBalance.farmStartFields)
        #expect(farm.fields[0] == FieldPlot())
        #expect(farm.fields[1] == FieldPlot(crop: .apple, plantedAt: Date(timeIntervalSinceReferenceDate: 20)))
        #expect(farm.animals[.cow] == AnimalPen(fedAt: Date(timeIntervalSinceReferenceDate: 30)))
        #expect(farm.animals[.hens] == AnimalPen())
        #expect(farm.animals.count == 2)
        #expect(farm.harvests == 4)
    }

    @Test func unreadableTasksAreDrawnAgainAndUnknownGoalsSkipped() throws {
        let json = Data(#"{"dailyTasks": {"day": 3, "tasks": [{"kind": "flyToTheMoon", "target": 1}]}, "achievementSteps": {"pets": 2, "ghosts": 1}, "dishesCooked": -4}"#.utf8)
        let state = try JSONDecoder().decode(GameState.self, from: json)
        #expect(state.dailyTasks == nil)
        #expect(state.achievementSteps == [.pets: 2])
        #expect(state.dishesCooked == 0)
    }

    @Test func petsKeepTheirOrderAndSkipUnknownOrDuplicateValues() throws {
        let json = Data(#"{"pets": ["rabbit", "dragon", "cat", "rabbit"]}"#.utf8)
        let state = try JSONDecoder().decode(GameState.self, from: json)
        #expect(state.pets == [.rabbit, .cat])
    }

    @Test func pantryAndDecorSkipUnknownOrEmptyEntries() throws {
        let json = Data(#"{"ingredients": {"flour": 2, "caviar": 3, "egg": 0}, "ownedDecor": ["plant", "fountain"]}"#.utf8)
        let state = try JSONDecoder().decode(GameState.self, from: json)
        #expect(state.ingredients == [.flour: 2])
        #expect(state.ownedDecor == [.plant])
    }

    @Test func pantryIsSavedAsAnObjectKeyedByName() throws {
        var state = GameState.newGame()
        state.ingredients = [.cheese: 4]
        let data = try JSONEncoder().encode(state)
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let pantry = object?["ingredients"] as? [String: Int]
        #expect(pantry == ["cheese": 4])
    }

    @Test func guestsSkipUnknownOrDuplicateEntries() throws {
        let json = Data(#"""
        {"guests": [{"guest": "anna", "wish": "pizza"}, {"guest": "santa", "wish": "pizza"},
                    {"guest": "mads", "wish": "sushi"}, {"guest": "anna", "wish": "pancakes"}],
         "friendship": {"anna": 2, "santa": 9, "mads": 0}}
        """#.utf8)
        let state = try JSONDecoder().decode(GameState.self, from: json)
        #expect(state.guests == [GuestVisit(guest: .anna, wish: .pizza)])
        #expect(state.friendship == [.anna: 2])
    }

    @Test func jobShiftsSkipUnknownJobs() throws {
        let json = Data(#"{"jobShifts": {"nails": 4, "astronaut": 2, "makeup": 0}}"#.utf8)
        let state = try JSONDecoder().decode(GameState.self, from: json)
        #expect(state.jobShifts == [.nails: 4])
    }

    @Test func friendsSkipUnknownEntriesAndKeepPartialProgress() throws {
        let json = Data(#"{"friends": {"sofie": {"hearts": 5, "lastGiftDay": 12}, "ghost": {"hearts": 9}, "nora": {}}}"#.utf8)
        let state = try JSONDecoder().decode(GameState.self, from: json)
        #expect(state.friends.count == 2)
        #expect(state.friends[.sofie] == FriendProgress(hearts: 5, lastChoreDay: nil, lastGiftDay: 12))
        #expect(state.friends[.nora] == FriendProgress())
    }

    @Test func friendsAreSavedAsAnObjectKeyedByName() throws {
        var state = GameState.newGame()
        state.friends[.viktor] = FriendProgress(hearts: 2)
        let data = try JSONEncoder().encode(state)
        let json = String(decoding: data, as: UTF8.self)
        #expect(json.contains(#""viktor""#))
    }

    @Test func carPaintMustBeOwnedAndKnown() throws {
        let unknown = try JSONDecoder().decode(GameState.self, from: Data(#"{"carPaint": "rainbow", "ownedCarPaints": ["rainbow", "blue"]}"#.utf8))
        #expect(unknown.carPaint == .red)
        #expect(unknown.ownedCarPaints == [.red, .blue])

        let notOwned = try JSONDecoder().decode(GameState.self, from: Data(#"{"carPaint": "gold", "ownedCarPaints": ["blue"]}"#.utf8))
        #expect(notOwned.carPaint == .red)

        let owned = try JSONDecoder().decode(GameState.self, from: Data(#"{"carPaint": "blue", "ownedCarPaints": ["blue"]}"#.utf8))
        #expect(owned.carPaint == .blue)
    }

    @Test func aSaveWithAWorkingStoveGetsGuestsOnLaunch() {
        var state = GameState.newGame()
        state.cleanedObjects.insert(.stove)
        state.repairedObjects.insert(.stove)
        service.save(state)
        let store = GameStore(saveService: service)
        #expect(!store.state.guests.isEmpty)
        #expect(service.load()?.guests == store.state.guests)
    }

    @Test func launchingWithoutAPetAsksForOne() {
        var state = GameState.newGame()
        state.flags.insert(.welcomeGiftClaimed)
        service.save(state)
        let store = GameStore(saveService: service)
        #expect(store.popup == .choosePet)
    }

    @Test func unknownObjectsFromNewerBuildsAreSkipped() throws {
        let json = Data(#"{"cleanedObjects": ["sofa", "hotTub"], "repairedObjects": ["piano"], "completedRooms": ["attic", "kitchen"]}"#.utf8)
        let state = try JSONDecoder().decode(GameState.self, from: json)
        #expect(state.cleanedObjects == [.sofa])
        #expect(state.repairedObjects.isEmpty)
        #expect(state.completedRooms == [.kitchen])
    }

    @Test func renovationProgressSurvivesARelaunch() {
        let store = GameStore(saveService: service)
        for _ in 0..<GameBalance.scrubsToClean {
            store.tapObject(.rug, at: nil)
        }
        store.repair(.rug)
        let relaunched = GameStore(saveService: service)
        #expect(relaunched.state.stage(of: .rug) == .repaired)
    }

    @Test func storeLoadsExistingSaveOnLaunch() {
        service.save(sampleState())
        let store = GameStore(saveService: service)
        #expect(store.state.coins == 4_321)
        #expect(store.displayedCoins == 4_321)
        #expect(store.state.flags.contains(.welcomeGiftClaimed))
    }

    @Test func storeAutosavesAfterReward() {
        let store = GameStore(saveService: service)
        store.grant(Reward(coins: 25, xp: 3), from: nil)
        #expect(service.load()?.coins == GameBalance.startingCoins + 25)
        #expect(service.load()?.totalXP == 3)
    }

    @Test func resetStartsAFreshGame() {
        service.save(sampleState())
        let store = GameStore(saveService: service)
        store.resetGame()
        #expect(store.state.coins == GameBalance.startingCoins)
        #expect(service.load()?.coins == GameBalance.startingCoins)
    }
}
