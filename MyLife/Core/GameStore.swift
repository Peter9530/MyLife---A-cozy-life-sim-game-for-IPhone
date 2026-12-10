import SwiftUI
import Observation

/// Which popup is on screen.
enum PopupKind: Equatable, Identifiable {
    case settings
    case levelUp(level: Int)
    case confirmReset
    case repair(HouseObjectID)
    case unlockRoom(RoomID)
    case roomComplete(RoomID)
    case choosePet
    case petArrived(PetKind)
    case shop
    case kitchen
    case cooking(RecipeID)
    case dishReady(RecipeID, stars: Int)
    case guest(GuestID)
    case friendship(GuestID, level: Int)
    case jobPlace(JobID)
    case garage
    case jobLevelUp(JobID, level: Int)
    case jobUnlocked(JobID)
    case friendsList
    case friendLevel(FriendID, level: Int)
    case tasks
    case buyFarm
    case buyZoo

    var id: String {
        switch self {
        case .settings: "settings"
        case .levelUp(let level): "levelUp-\(level)"
        case .confirmReset: "confirmReset"
        case .repair(let object): "repair-\(object.rawValue)"
        case .unlockRoom(let room): "unlockRoom-\(room.rawValue)"
        case .roomComplete(let room): "roomComplete-\(room.rawValue)"
        case .choosePet: "choosePet"
        case .petArrived(let pet): "petArrived-\(pet.rawValue)"
        case .shop: "shop"
        case .kitchen: "kitchen"
        case .cooking(let recipe): "cooking-\(recipe.rawValue)"
        case .dishReady(let recipe, let stars): "dishReady-\(recipe.rawValue)-\(stars)"
        case .guest(let guest): "guest-\(guest.rawValue)"
        case .friendship(let guest, let level): "friendship-\(guest.rawValue)-\(level)"
        case .jobPlace(let job): "jobPlace-\(job.rawValue)"
        case .garage: "garage"
        case .jobLevelUp(let job, let level): "jobLevelUp-\(job.rawValue)-\(level)"
        case .jobUnlocked(let job): "jobUnlocked-\(job.rawValue)"
        case .friendsList: "friendsList"
        case .friendLevel(let friend, let level): "friendLevel-\(friend.rawValue)-\(level)"
        case .tasks: "tasks"
        case .buyFarm: "buyFarm"
        case .buyZoo: "buyZoo"
        }
    }

    var dismissesOnBackgroundTap: Bool {
        switch self {
        case .settings, .confirmReset, .repair, .unlockRoom, .shop, .kitchen, .guest, .jobPlace, .garage, .friendsList,
             .tasks, .buyFarm, .buyZoo: true
        case .levelUp, .roomComplete, .choosePet, .petArrived, .cooking, .dishReady, .friendship, .jobLevelUp, .jobUnlocked,
             .friendLevel: false
        }
    }
}

struct ToastMessage: Identifiable, Equatable {
    let id = UUID()
    let icon: String
    let text: String
}

/// Coins or XP flying from where they were earned to the HUD.
struct RewardFlight: Identifiable, Equatable {
    enum Kind: Equatable { case coins, xp }

    let id = UUID()
    let kind: Kind
    let amount: Int
    let origin: CGPoint
    let target: CGPoint
    let pieces: Int
}

struct NextGoal: Equatable {
    let icon: String
    let text: String
}

/// The heart of the game: owns the `GameState`, applies every player action,
/// autosaves after each meaningful change and drives HUD feedback (flights, toasts, popups).
@MainActor
@Observable
final class GameStore {
    private(set) var state: GameState
    /// What the HUD shows. Lags behind `state` while coins are flying, then catches up.
    private(set) var displayedCoins: Int
    private(set) var displayedXP: Int
    var popup: PopupKind?
    /// The work shift on screen (not saved: closing the app ends it).
    private(set) var activeShift: JobShift?
    /// The town map is on screen.
    private(set) var showsTown = false
    /// The friend whose home is on screen (not saved).
    private(set) var visitingFriend: FriendID?
    /// The farm is on screen.
    private(set) var showsFarm = false
    /// The zoo is on screen.
    private(set) var showsZoo = false
    private(set) var toast: ToastMessage?
    private(set) var flights: [RewardFlight] = []
    /// Scrub taps on dirty objects so far. Not saved: a half-scrubbed object simply starts over.
    private(set) var scrubs: [HouseObjectID: Int] = [:]
    var showsDesignGallery = false

    /// Window-space centers of the HUD's coin icon and level star (reported by the HUD).
    var coinTarget = CGPoint(x: 330, y: 70)
    var xpTarget = CGPoint(x: 44, y: 70)

    private let saveService: SaveService?
    private let feedback: any FeedbackPlaying
    @ObservationIgnored private var toastTask: Task<Void, Never>?
    @ObservationIgnored private var safetySyncTask: Task<Void, Never>?
    /// Popups waiting for the one on screen to close.
    @ObservationIgnored private var popupQueue: [PopupKind] = []
    /// Popups to show once the flying rewards have landed (level-ups, room celebrations).
    @ObservationIgnored private var pendingPopups: [PopupKind] = []
    /// Where the tap that opened a repair/unlock popup happened, so the reward flies from there.
    @ObservationIgnored private var actionOrigin: CGPoint?
    /// The clock, so tests can move to another day.
    @ObservationIgnored var now: () -> Date = { .now }

    init(saveService: SaveService?, feedback: any FeedbackPlaying = SilentFeedback()) {
        let loaded = saveService?.load()
        let initial = loaded ?? GameState.newGame()
        self.state = initial
        self.displayedCoins = initial.coins
        self.displayedXP = initial.totalXP
        self.saveService = saveService
        self.feedback = feedback
        feedback.apply(initial.settings)
        if loaded == nil {
            saveService?.save(initial)
        }
        // Saves from before guests existed (or with free spots) get their guests now.
        if !fillGuestQueue().isEmpty {
            saveService?.save(state)
        }
        refreshDailyTasks()
        // A save from before pets existed (or the app closed before choosing): ask now.
        if initial.flags.contains(.welcomeGiftClaimed) && initial.needsFirstPet {
            popup = .choosePet
        }
    }

    // MARK: - Derived values

    var displayedProgress: LevelProgress {
        Progression.progress(forTotalXP: displayedXP)
    }

    var houseSnapshot: HouseSnapshot {
        var rooms: [RoomID: RoomVisualState] = [:]
        for room in RoomID.allCases {
            switch state.unlockStatus(for: room) {
            case .unlocked:
                rooms[room] = .open(renovated: state.isRenovated(room))
            case .available(let cost):
                rooms[room] = .unlockable(cost: cost)
            case .needsLevel, .needsRenovatedRooms:
                rooms[room] = .locked(level: room.unlockLevel)
            }
        }
        var objects: [HouseObjectID: ObjectStage] = [:]
        for object in HouseObjectID.allCases {
            objects[object] = state.stage(of: object)
        }
        return HouseSnapshot(
            rooms: rooms,
            objects: objects,
            scrubs: scrubs,
            showsWelcomeGift: !state.flags.contains(.welcomeGiftClaimed),
            pets: state.pets,
            decor: state.ownedDecor,
            kitchenIsOpen: state.kitchenIsOpen,
            guests: state.guests
        )
    }

    /// The small next step shown under the HUD, so there's always something to aim for.
    var nextGoal: NextGoal {
        if !state.flags.contains(.welcomeGiftClaimed) {
            return NextGoal(icon: "gift.fill", text: String(localized: "Åbn din velkomstgave i stuen"))
        }
        if state.needsFirstPet {
            return NextGoal(icon: "pawprint.fill", text: String(localized: "Vælg dit første kæledyr"))
        }
        if state.kitchenIsOpen && !state.flags.contains(.cookedFirstDish) {
            return NextGoal(icon: "frying.pan.fill", text: String(localized: "Lav mad på komfuret"))
        }
        if !state.guests.isEmpty && state.friendship.isEmpty {
            return NextGoal(icon: "person.fill", text: String(localized: "Tryk på en gæst foran huset"))
        }
        if state.isRenovated(.livingRoom) && state.jobShifts.isEmpty && state.jobStatus(.nails) == .available {
            return NextGoal(icon: "car.fill", text: String(localized: "Kør til neglesalonen og tag en vagt"))
        }
        if state.placeStatus(.friends) == .open && state.friends.isEmpty {
            return NextGoal(icon: "person.2.fill", text: String(localized: "Kør til Venner og besøg en ven"))
        }
        // Not during the first rooms: the tutorial steps come first.
        if state.farm == nil, case .available(let cost) = state.farmStatus, state.coins >= cost {
            return NextGoal(icon: "leaf.fill", text: String(localized: "Kør til gården og køb den"))
        }
        if state.zoo == nil, case .available(let cost) = state.zooStatus, state.coins >= cost {
            return NextGoal(icon: "pawprint.fill", text: String(localized: "Kør til zoo og køb den"))
        }
        if hasClaimableTasks && GameBalance.startingRooms.allSatisfy({ state.isRenovated($0) }) {
            return NextGoal(icon: "checklist", text: String(localized: "Hent din belønning under Opgaver"))
        }
        // Work left in the open rooms, one room at a time: first clean, then repair.
        for room in RoomID.allCases where state.unlockedRooms.contains(room) && !state.isRenovated(room) {
            let objects = HouseObjectID.objects(in: room)
            let dirty = objects.filter { state.stage(of: $0) == .dirty }
            let roomName = String(localized: room.definiteName)
            if !dirty.isEmpty {
                let done = objects.count - dirty.count
                return NextGoal(icon: "bubbles.and.sparkles.fill",
                                text: String(localized: "Gør rent i \(roomName) (\(done)/\(objects.count))"))
            }
            if let object = objects.first(where: { state.stage(of: $0) == .clean }) {
                let name = String(localized: object.definiteName)
                return NextGoal(icon: "hammer.fill", text: String(localized: "Reparér \(name)"))
            }
        }
        // Everything open is done: point at the next room.
        if let room = state.nextLockedRoom {
            let name = String(localized: room.definiteName)
            if case .available = state.unlockStatus(for: room) {
                return NextGoal(icon: "lock.open.fill", text: String(localized: "Tryk på hængelåsen og åbn \(name)"))
            }
            return NextGoal(icon: "lock.fill", text: String(localized: "Nå niveau \(room.unlockLevel) for at åbne \(name)"))
        }
        return NextGoal(icon: "heart.fill", text: String(localized: "Gør huset til dit drømmehjem"))
    }

    // MARK: - Economy actions

    /// Gives the player a reward. With an `origin` (window coordinates) the coins and XP
    /// visibly fly to the HUD; without one the counters update immediately.
    func grant(_ reward: Reward, from origin: CGPoint?) {
        guard !reward.isEmpty else { return }
        let result = state.apply(reward)
        persist()
        if result.didLevelUp {
            pendingPopups.append(.levelUp(level: result.newLevel))
        }
        guard let origin else {
            syncDisplayed()
            presentPendingPopups()
            return
        }
        if reward.coins > 0 {
            flights.append(RewardFlight(kind: .coins, amount: reward.coins, origin: origin, target: coinTarget,
                                        pieces: min(8, max(3, reward.coins / 15))))
        }
        if reward.xp > 0 {
            flights.append(RewardFlight(kind: .xp, amount: reward.xp, origin: origin, target: xpTarget,
                                        pieces: min(5, max(2, reward.xp / 10))))
        }
        feedback.play(.sparkle)
        scheduleSafetySync()
    }

    /// Spends coins. Returns false (and tells the player) if they can't afford it.
    @discardableResult
    func spend(_ price: Int) -> Bool {
        guard state.spend(price) else {
            notEnoughCoins()
            return false
        }
        displayedCoins = max(0, displayedCoins - price)
        persist()
        return true
    }

    /// Called by the flight overlay when the last piece of a flight reaches the HUD.
    func flightLanded(_ id: UUID) {
        guard let index = flights.firstIndex(where: { $0.id == id }) else { return }
        let flight = flights.remove(at: index)
        switch flight.kind {
        case .coins:
            displayedCoins = min(state.coins, displayedCoins + flight.amount)
            feedback.play(.coin)
        case .xp:
            displayedXP = min(state.totalXP, displayedXP + flight.amount)
            feedback.play(.pop)
        }
        feedback.haptic(.light)
        if flights.isEmpty {
            syncDisplayed()
            presentPendingPopups()
        }
    }

    // MARK: - House

    func handle(_ event: HouseSceneEvent) {
        switch event {
        case .tappedWelcomeGift(let point):
            claimWelcomeGift(from: point)
        case .tappedObject(let object, let point):
            tapObject(object, at: point)
        case .tappedRoom(let room):
            feedback.haptic(.selection)
            if state.isRenovated(room) {
                showToast(String(localized: "Så hyggeligt her!"), icon: "heart.fill")
            } else {
                showToast(String(localized: "Tryk på tingene for at gøre rent og reparere"), icon: "hand.tap.fill")
            }
        case .tappedLockedRoom(let room, let point):
            tapLockedRoom(room, at: point)
        case .tappedPet(let pet):
            petPet(pet)
        case .tappedGuest(let guest):
            tapGuest(guest)
        }
    }

    // MARK: - Town

    func openTown() {
        feedback.play(.pop)
        feedback.haptic(.selection)
        showsTown = true
    }

    func closeTown() {
        guard showsTown else { return }
        feedback.haptic(.selection)
        showsTown = false
    }

    /// The car sets off on the town map.
    func startDriving() {
        feedback.play(.tap)
        feedback.haptic(.medium)
    }

    /// The car has arrived at a place (or the player tapped the place the car is already at).
    func enterPlace(_ place: TownPlace) {
        guard state.placeStatus(place) == .open else {
            explainLockedPlace(place)
            return
        }
        track(.drive)
        switch place {
        case .home:
            closeTown()
        case .market:
            openShop()
        case .garage:
            feedback.haptic(.selection)
            present(.garage)
        case .nailSalon, .makeupStudio:
            guard let job = place.job else { return }
            feedback.haptic(.selection)
            present(.jobPlace(job))
        case .friends:
            feedback.haptic(.selection)
            present(.friendsList)
        case .farm:
            feedback.haptic(.selection)
            if state.farm == nil {
                present(.buyFarm)
            } else {
                showsFarm = true
            }
        case .zoo:
            feedback.haptic(.selection)
            if state.zoo == nil {
                present(.buyZoo)
            } else {
                showsZoo = true
            }
        }
    }

    /// Tells the player why a place on the map is closed.
    func explainLockedPlace(_ place: TownPlace) {
        let name = String(localized: place.displayName)
        feedback.play(.error)
        feedback.haptic(.warning)
        switch state.placeStatus(place) {
        case .open:
            return
        case .needsLevel(let level):
            showToast(String(localized: "\(name) åbner på niveau \(level)"), icon: "lock.fill")
        case .needsJob(let job, let level):
            let jobName = String(localized: job.displayName)
            showToast(String(localized: "\(name) åbner, når \(jobName) når niveau \(level)"), icon: "lock.fill")
        case .comingLater:
            showToast(String(localized: "\(name) kommer senere"), icon: "hammer.fill")
        }
    }

    func buyCarPaint(_ paint: CarPaint, from origin: CGPoint?) {
        let price = GameBalance.carPaintPrice(paint)
        guard let reward = state.buyCarPaint(paint) else {
            if case .available = state.carPaintStatus(paint) { notEnoughCoins() }
            return
        }
        displayedCoins = max(0, displayedCoins - price)
        feedback.play(.unlock)
        feedback.haptic(.success)
        grant(reward, from: origin)
        if reward.isEmpty { persist() }
    }

    func selectCarPaint(_ paint: CarPaint) {
        guard paint != state.carPaint, state.selectCarPaint(paint) else { return }
        feedback.play(.pop)
        feedback.haptic(.selection)
        persist()
    }

    // MARK: - Friends

    /// Today's number for the once-a-day visits.
    var today: Int { GameDay.number(for: now()) }

    /// Goes into a friend's home (from the friends list).
    func visitFriend(_ friend: FriendID) {
        guard state.friendStatus(friend) == .available else {
            feedback.play(.error)
            feedback.haptic(.warning)
            let name = String(localized: friend.name)
            showToast(String(localized: "Du kan blive ven med \(name) på niveau \(friend.unlockLevel)"), icon: "lock.fill")
            return
        }
        if popup == .friendsList { dismissPopup() }
        feedback.play(.pop)
        feedback.haptic(.medium)
        visitingFriend = friend
    }

    /// Back to the town map.
    func leaveFriend() {
        guard visitingFriend != nil else { return }
        feedback.haptic(.selection)
        visitingFriend = nil
    }

    /// One thing tidied away at the friend's home.
    func tidyUp() {
        feedback.play(.scrub)
        feedback.haptic(.light)
    }

    /// Everything is tidy: pay and a heart (once a day).
    func finishChore(for friend: FriendID, from origin: CGPoint?) {
        guard let outcome = state.doChore(for: friend, today: today) else { return }
        track(.helpFriend)
        feedback.play(.sparkle)
        feedback.haptic(.success)
        let name = String(localized: friend.name)
        showToast(String(localized: "\(name) siger tak for hjælpen!"), icon: "heart.fill")
        receive(outcome, from: friend, origin: origin)
    }

    /// Gives the friend's favourite ingredient, buying one first if the pantry has none.
    func giveFriendGift(_ friend: FriendID, from origin: CGPoint?) {
        guard state.canGiveGift(to: friend, today: today) else { return }
        if state.count(of: friend.likes) == 0 {
            let price = GameBalance.price(of: friend.likes)
            // Bought on the way (the kitchen doesn't need to be open for this).
            guard state.spend(price) else {
                notEnoughCoins()
                return
            }
            state.ingredients[friend.likes, default: 0] += 1
            displayedCoins = max(0, displayedCoins - price)
            feedback.play(.coin)
        }
        guard let outcome = state.giveGift(to: friend, today: today) else {
            persist()
            return
        }
        track(.giveGift)
        feedback.play(.pet)
        feedback.haptic(.success)
        let name = String(localized: friend.name)
        showToast(String(localized: "\(name) bliver så glad for gaven!"), icon: "gift.fill")
        receive(outcome, from: friend, origin: origin)
    }

    private func receive(_ outcome: FriendOutcome, from friend: FriendID, origin: CGPoint?) {
        grant(outcome.reward, from: origin)
        if let level = outcome.newLevel {
            presentAfterRewards(.friendLevel(friend, level: level))
        }
        persist()
    }

    // MARK: - Farm

    func buyFarm(from origin: CGPoint?) {
        let price = GameBalance.farmPrice
        guard let reward = state.buyFarm() else {
            if case .available = state.farmStatus { notEnoughCoins() }
            return
        }
        if popup == .buyFarm { dismissPopup() }
        displayedCoins = max(0, displayedCoins - price)
        feedback.play(.unlock)
        feedback.haptic(.success)
        showToast(String(localized: "Gården er din!"), icon: "leaf.fill")
        grant(reward, from: origin)
        showsFarm = true
    }

    func closeFarm() {
        guard showsFarm else { return }
        feedback.haptic(.selection)
        showsFarm = false
    }

    func plant(_ crop: CropID, in field: Int) {
        let cost = GameBalance.crop(crop).seedCost
        guard state.plant(crop, in: field, now: now()) else {
            if state.plotStage(field, now: now()) == .empty { notEnoughCoins() }
            return
        }
        displayedCoins = max(0, displayedCoins - cost)
        feedback.play(.pop)
        feedback.haptic(.light)
        persist()
    }

    func harvest(_ field: Int, from origin: CGPoint?) {
        guard let harvest = state.harvest(field, now: now()) else { return }
        receive(harvest, from: origin)
    }

    func feed(_ animal: FarmAnimal) {
        let cost = GameBalance.animal(animal).feedCost
        guard state.feed(animal, now: now()) else {
            if state.penStage(animal, now: now()) == .hungry { notEnoughCoins() }
            return
        }
        displayedCoins = max(0, displayedCoins - cost)
        feedback.play(.pet)
        feedback.haptic(.light)
        persist()
    }

    func collect(_ animal: FarmAnimal, from origin: CGPoint?) {
        guard let harvest = state.collect(animal, now: now()) else { return }
        receive(harvest, from: origin)
    }

    func buyField() {
        guard let price = state.nextFieldPrice else { return }
        guard state.buyField() else {
            notEnoughCoins()
            return
        }
        displayedCoins = max(0, displayedCoins - price)
        feedback.play(.unlock)
        feedback.haptic(.success)
        showToast(String(localized: "En ny mark er klar"), icon: "leaf.fill")
        persist()
    }

    func buyAnimal(_ animal: FarmAnimal) {
        let price = GameBalance.animal(animal).price
        guard state.buyAnimal(animal) else {
            if state.farm?.animals[animal] == nil { notEnoughCoins() }
            return
        }
        displayedCoins = max(0, displayedCoins - price)
        feedback.play(.pet)
        feedback.haptic(.success)
        let name = String(localized: animal.displayName)
        showToast(String(localized: "\(name) er flyttet ind på gården!"), icon: "heart.fill")
        persist()
    }

    /// Sells everything of one ingredient from the pantry at the market price.
    func sellAll(_ ingredient: IngredientID, from origin: CGPoint?) {
        guard let reward = state.sellAll(ingredient) else { return }
        feedback.play(.coin)
        feedback.haptic(.medium)
        grant(reward, from: origin)
    }

    private func receive(_ harvest: FarmHarvest, from origin: CGPoint?) {
        track(.harvest)
        feedback.play(.sparkle)
        feedback.haptic(.medium)
        let name = String(localized: harvest.ingredient.displayName)
        showToast(String(localized: "\(harvest.ingredient.emoji) +\(harvest.amount) \(name)"), icon: "basket.fill")
        grant(harvest.reward, from: origin)
    }

    // MARK: - Zoo

    func buyZoo(from origin: CGPoint?) {
        let price = GameBalance.zooPrice
        guard let reward = state.buyZoo(now: now()) else {
            if case .available = state.zooStatus { notEnoughCoins() }
            return
        }
        if popup == .buyZoo { dismissPopup() }
        displayedCoins = max(0, displayedCoins - price)
        feedback.play(.unlock)
        feedback.haptic(.success)
        showToast(String(localized: "Zoo'en er din!"), icon: "pawprint.fill")
        grant(reward, from: origin)
        showsZoo = true
    }

    func closeZoo() {
        guard showsZoo else { return }
        feedback.haptic(.selection)
        showsZoo = false
    }

    /// Takes the visitors' ticket money from the cash box.
    func collectZooCash(from origin: CGPoint?) {
        guard let reward = state.collectZooCash(now: now()) else { return }
        feedback.play(.coin)
        feedback.haptic(.medium)
        grant(reward, from: origin)
    }

    func feedZooAnimal(_ animal: ZooAnimalID, from origin: CGPoint?) {
        let cost = GameBalance.zooAnimal(animal).feedCost
        guard let reward = state.feedZooAnimal(animal, now: now()) else {
            if state.zooAnimalStage(animal, now: now()) == .hungry { notEnoughCoins() }
            return
        }
        displayedCoins = max(0, displayedCoins - cost)
        track(.feedZooAnimals)
        feedback.play(.pet)
        feedback.haptic(.light)
        grant(reward, from: origin)
    }

    /// A tap on a zoo animal: it hops (in the view) and makes a happy sound.
    func greetZooAnimal() {
        feedback.play(.pet)
        feedback.haptic(.light)
    }

    func buyZooAnimal(_ animal: ZooAnimalID) {
        let price = GameBalance.zooAnimal(animal).price
        guard state.buyZooAnimal(animal, now: now()) else {
            if case .forSale = state.zooAnimalStage(animal, now: now()), state.zoo != nil { notEnoughCoins() }
            return
        }
        displayedCoins = max(0, displayedCoins - price)
        feedback.play(.unlock)
        feedback.haptic(.success)
        let name = String(localized: animal.displayName)
        showToast(String(localized: "\(name) er flyttet ind i zoo!"), icon: "heart.fill")
        persist()
    }

    // MARK: - Tasks

    /// Something waits under "Opgaver" (the HUD shows a dot).
    var hasClaimableTasks: Bool { state.hasClaimableTasks(today: today) }

    /// Draws today's tasks when a new day has started.
    func refreshDailyTasks() {
        var generator = SystemRandomNumberGenerator()
        if state.refreshDailyTasks(today: today, using: &generator) {
            persist()
        }
    }

    func openTasks() {
        refreshDailyTasks()
        feedback.haptic(.selection)
        present(.tasks)
    }

    func claimDailyTask(_ kind: DailyTaskKind, from origin: CGPoint?) {
        guard let reward = state.claimDailyTask(kind, today: today) else { return }
        feedback.haptic(.success)
        grant(reward, from: origin)
    }

    func openDailyChest(from origin: CGPoint?) {
        guard let reward = state.openDailyChest(today: today) else { return }
        feedback.play(.unlock)
        feedback.haptic(.success)
        showToast(String(localized: "Dagens kiste er åbnet!"), icon: "gift.fill")
        grant(reward, from: origin)
    }

    func claimAchievement(_ achievement: Achievement, from origin: CGPoint?) {
        guard let reward = state.claimAchievement(achievement) else { return }
        feedback.haptic(.success)
        grant(reward, from: origin)
    }

    /// Counts something the player did towards today's tasks.
    private func track(_ kind: DailyTaskKind) {
        refreshDailyTasks()
        if state.recordTask(kind, today: today) {
            persist()
        }
    }

    private func trackDish(stars: Int) {
        track(.cook)
        if stars >= 3 { track(.perfectDish) }
    }

    // MARK: - Jobs

    /// Starts a shift of customers (shown full screen until the pay is collected).
    func startShift(_ job: JobID) {
        var generator = SystemRandomNumberGenerator()
        guard activeShift == nil, let shift = state.makeShift(job, using: &generator) else {
            feedback.play(.error)
            feedback.haptic(.warning)
            return
        }
        if popup == .jobPlace(job) { dismissPopup() }
        feedback.play(.pop)
        feedback.haptic(.medium)
        activeShift = shift
    }

    /// A dab of polish or makeup.
    func beautyBrush() {
        feedback.play(.tap)
        feedback.haptic(.light)
    }

    /// The current customer is done; their stars are kept until the pay is collected.
    func finishCustomer(stars: Int) {
        guard var shift = activeShift, !shift.isFinished else { return }
        let stars = min(max(stars, 1), 3)
        shift.stars.append(stars)
        activeShift = shift
        feedback.play(stars == 3 ? .sparkle : .pop)
        feedback.haptic(stars == 3 ? .success : .medium)
    }

    /// Leaves the shift early: nothing is earned.
    func quitShift() {
        guard activeShift != nil else { return }
        activeShift = nil
        feedback.haptic(.selection)
    }

    /// Pays the finished shift and closes the job screen.
    func collectShiftPay(from origin: CGPoint?) {
        guard let shift = activeShift else { return }
        activeShift = nil
        guard let outcome = state.finishShift(shift) else { return }
        track(.workShift)
        feedback.play(.coin)
        feedback.haptic(.success)
        grant(outcome.reward, from: origin)
        if let level = outcome.newJobLevel {
            presentAfterRewards(.jobLevelUp(shift.job, level: level))
        }
        if let job = outcome.unlockedJob {
            presentAfterRewards(.jobUnlocked(job))
        }
    }

    // MARK: - Guests

    /// Opens the guest's wish.
    func tapGuest(_ guest: GuestID) {
        guard state.visit(of: guest) != nil else { return }
        feedback.play(.pop)
        feedback.haptic(.selection)
        present(.guest(guest))
    }

    /// Starts cooking what the guest wished for (buying missing ingredients first).
    func cookForGuest(_ guest: GuestID) {
        guard let visit = state.visit(of: guest) else { return }
        switch state.cookStatus(for: visit.wish) {
        case .missing:
            buyMissingAndCook(visit.wish)
        default:
            startCooking(visit.wish)
        }
    }

    /// Gives the finished dish to the guest who wished for it.
    func serveGuest(_ guest: GuestID, stars: Int, from origin: CGPoint?) {
        let recipe = state.visit(of: guest)?.wish
        guard let outcome = state.serve(guest, stars: stars) else {
            if let recipe, popup == .dishReady(recipe, stars: stars) { dismissPopup() }
            return
        }
        if let recipe, popup == .dishReady(recipe, stars: stars) { dismissPopup() }
        feedback.play(.pet)
        feedback.haptic(.success)
        let name = String(localized: guest.name)
        showToast(String(localized: "\(name) siger tak for maden!"), icon: "heart.fill")
        // The next guest is someone else, so the one leaving can walk off first.
        // (Before tracking: saving fills free spots with anyone.)
        fillGuestQueue(excluding: guest)
        trackDish(stars: stars)
        track(.serveGuest)
        grant(outcome.reward, from: origin)
        if let level = outcome.newFriendshipLevel {
            presentAfterRewards(.friendship(guest, level: level))
        }
        persist()
    }

    // MARK: - Kitchen & shop

    func openShop() {
        guard state.kitchenIsOpen else {
            feedback.play(.error)
            feedback.haptic(.warning)
            showToast(String(localized: "Butikken åbner, når komfuret i køkkenet er repareret"), icon: "basket.fill")
            return
        }
        feedback.haptic(.selection)
        present(.shop)
    }

    /// The recipe list (tap on the repaired stove).
    func openKitchen() {
        guard state.kitchenIsOpen else { return }
        feedback.haptic(.selection)
        if popup == nil {
            present(.kitchen)
        } else {
            popup = .kitchen
        }
    }

    /// Starts the cooking mini-game. Ingredients are only used when the dish is sold.
    func startCooking(_ recipe: RecipeID) {
        guard state.cookStatus(for: recipe) == .ready else {
            feedback.play(.error)
            feedback.haptic(.warning)
            return
        }
        feedback.haptic(.medium)
        popup = .cooking(recipe)
    }

    /// Buys whatever a recipe is missing, then starts cooking.
    func buyMissingAndCook(_ recipe: RecipeID) {
        guard case .missing = state.cookStatus(for: recipe) else {
            startCooking(recipe)
            return
        }
        let price = state.priceOfMissing(for: recipe)
        guard state.buyMissing(for: recipe) else {
            notEnoughCoins()
            return
        }
        displayedCoins = max(0, displayedCoins - price)
        feedback.play(.coin)
        persist()
        startCooking(recipe)
    }

    /// The mini-game is over: show the dish and its stars.
    func finishCooking(_ recipe: RecipeID, grades: [StepGrade]) {
        guard popup == .cooking(recipe) else { return }
        let stars = GameBalance.stars(for: grades)
        popup = .dishReady(recipe, stars: stars)
        feedback.play(.sparkle)
        feedback.haptic(stars == 3 ? .success : .medium)
    }

    /// One tap on the chopping board.
    func cookingChop() {
        feedback.play(.scrub)
        feedback.haptic(.light)
    }

    /// Feedback when a timing step (or the chopping) is done.
    func cookingStepDone(_ grade: StepGrade) {
        switch grade {
        case .perfect:
            feedback.play(.sparkle)
            feedback.haptic(.success)
        case .good:
            feedback.play(.pop)
            feedback.haptic(.medium)
        case .miss:
            feedback.play(.tap)
            feedback.haptic(.light)
        }
    }

    /// Leaves the mini-game without cooking (nothing is used up).
    func cancelCooking() {
        if case .cooking = popup {
            popup = .kitchen
        }
    }

    /// Sells the finished dish: uses the ingredients and pays coins + XP.
    func sellDish(_ recipe: RecipeID, stars: Int, from origin: CGPoint?) {
        guard let reward = state.cook(recipe, stars: stars) else {
            if popup == .dishReady(recipe, stars: stars) { dismissPopup() }
            return
        }
        if popup == .dishReady(recipe, stars: stars) { dismissPopup() }
        trackDish(stars: stars)
        grant(reward, from: origin)
    }

    func buyIngredient(_ ingredient: IngredientID) {
        let price = GameBalance.price(of: ingredient)
        guard state.buy(ingredient) else {
            notEnoughCoins()
            return
        }
        displayedCoins = max(0, displayedCoins - price)
        feedback.play(.coin)
        feedback.haptic(.light)
        persist()
    }

    func buyDecor(_ decor: DecorID, from origin: CGPoint?) {
        let price = GameBalance.decorPrice(decor)
        guard let reward = state.buyDecor(decor) else {
            if case .available = state.decorStatus(decor) { notEnoughCoins() }
            return
        }
        displayedCoins = max(0, displayedCoins - price)
        feedback.play(.unlock)
        feedback.haptic(.success)
        let name = String(localized: decor.displayName)
        let room = String(localized: decor.room.definiteName)
        showToast(String(localized: "\(name) er sat op i \(room)"), icon: "sparkles")
        grant(reward, from: origin)
        if reward.isEmpty { persist() }
    }

    // MARK: - Pets

    /// Picks the first pet (from the popup shown after the welcome gift).
    func choosePet(_ pet: PetKind) {
        guard state.adoptFirstPet(pet) else { return }
        if popup == .choosePet { dismissPopup() }
        feedback.play(.pet)
        feedback.haptic(.success)
        let name = String(localized: pet.petName)
        showToast(String(localized: "\(name) er flyttet ind!"), icon: "heart.fill")
        // Older saves may already have opened rooms: their pets arrive right away.
        for newcomer in state.welcomeNewPets() {
            presentAfterRewards(.petArrived(newcomer))
        }
        persist()
    }

    /// Petting is pure joy: hearts and a happy sound, no rewards.
    func petPet(_ pet: PetKind) {
        guard state.pets.contains(pet) else { return }
        track(.petPets)
        feedback.play(.pet)
        feedback.haptic(.light)
        let name = String(localized: pet.petName)
        showToast(String(localized: "\(name) er glad for dig"), icon: "heart.fill")
    }

    // MARK: - Cleaning & repairing

    /// Scrubs a dirty object, or offers to repair a clean one.
    func tapObject(_ object: HouseObjectID, at point: CGPoint?) {
        guard state.unlockedRooms.contains(object.room) else { return }
        switch state.stage(of: object) {
        case .dirty:
            scrub(object, at: point)
        case .clean:
            feedback.haptic(.selection)
            actionOrigin = point
            present(.repair(object))
        case .repaired:
            if object == .stove && state.kitchenIsOpen {
                openKitchen()
                return
            }
            feedback.play(.pop)
            feedback.haptic(.selection)
        }
    }

    private func scrub(_ object: HouseObjectID, at point: CGPoint?) {
        let count = (scrubs[object] ?? 0) + 1
        feedback.play(.scrub)
        guard count >= GameBalance.scrubsToClean else {
            scrubs[object] = count
            feedback.haptic(.light)
            return
        }
        scrubs[object] = nil
        guard let reward = state.clean(object) else { return }
        track(.clean)
        feedback.haptic(.medium)
        if reward.isEmpty {
            persist()
        } else {
            grant(reward, from: point)
        }
    }

    /// Pays for a repair (from the repair popup). Finishing a room adds its bonus and a celebration.
    func repair(_ object: HouseObjectID) {
        let cost = GameBalance.repairCost(for: object)
        switch state.repair(object) {
        case .repaired(let completedRoom):
            track(.repair)
            if popup == .repair(object) { dismissPopup() }
            displayedCoins = max(0, displayedCoins - cost)
            feedback.play(.repair)
            feedback.haptic(.success)
            if object == .stove {
                showToast(String(localized: "Komfuret virker! Tryk på det for at lave mad"), icon: "frying.pan.fill")
            }
            var reward = GameBalance.repairReward(for: object)
            if let room = completedRoom {
                reward = reward + GameBalance.completionBonus(for: room)
                pendingPopups.append(.roomComplete(room))
            }
            let origin = actionOrigin
            actionOrigin = nil
            if reward.isEmpty {
                persist()
                presentPendingPopups()
            } else {
                grant(reward, from: origin)
            }
        case .cannotAfford:
            notEnoughCoins()
        case .notAvailable:
            if popup == .repair(object) { dismissPopup() }
        }
    }

    // MARK: - Opening rooms

    func tapLockedRoom(_ room: RoomID, at point: CGPoint?) {
        let name = String(localized: room.definiteName)
        switch state.unlockStatus(for: room) {
        case .unlocked:
            return
        case .needsLevel(let level):
            feedback.play(.error)
            feedback.haptic(.warning)
            let title = String(localized: room.displayName)
            showToast(String(localized: "\(title) låses op på niveau \(level)"), icon: "lock.fill")
        case .needsRenovatedRooms:
            feedback.play(.error)
            feedback.haptic(.warning)
            showToast(String(localized: "Sæt dine andre rum i stand, før du åbner \(name)"), icon: "hammer.fill")
        case .available:
            feedback.haptic(.selection)
            actionOrigin = point
            present(.unlockRoom(room))
        }
    }

    /// Pays for and opens a room (from the unlock popup).
    func unlockRoom(_ room: RoomID) {
        let cost = GameBalance.unlockCost(for: room)
        switch state.unlock(room) {
        case .unlocked:
            if popup == .unlockRoom(room) { dismissPopup() }
            displayedCoins = max(0, displayedCoins - cost)
            feedback.play(.unlock)
            feedback.haptic(.success)
            let name = String(localized: room.definiteName)
            showToast(String(localized: "Du har åbnet \(name)!"), icon: "lock.open.fill")
            let origin = actionOrigin
            actionOrigin = nil
            let newcomers = state.welcomeNewPets()
            let reward = GameBalance.unlockReward(for: room)
            if reward.isEmpty {
                persist()
            } else {
                grant(reward, from: origin)
            }
            for pet in newcomers {
                presentAfterRewards(.petArrived(pet))
            }
        case .cannotAfford:
            notEnoughCoins()
        case .notAvailable:
            if popup == .unlockRoom(room) { dismissPopup() }
        }
    }

    func claimWelcomeGift(from point: CGPoint?) {
        guard !state.flags.contains(.welcomeGiftClaimed) else { return }
        state.flags.insert(.welcomeGiftClaimed)
        feedback.haptic(.medium)
        grant(GameBalance.welcomeGift, from: point)
        if state.needsFirstPet {
            presentAfterRewards(.choosePet)
        }
    }

    // MARK: - Menus

    func openSettings() {
        popup = .settings
    }

    /// Shows a popup now, or right after the one on screen closes.
    func present(_ kind: PopupKind) {
        if popup == nil {
            show(kind)
        } else {
            popupQueue.append(kind)
        }
    }

    func dismissPopup() {
        if popupQueue.isEmpty {
            popup = nil
        } else {
            show(popupQueue.removeFirst())
        }
    }

    func setSound(_ on: Bool) {
        state.settings.soundOn = on
        settingsChanged()
    }

    func setMusic(_ on: Bool) {
        state.settings.musicOn = on
        settingsChanged()
    }

    func setHaptics(_ on: Bool) {
        state.settings.hapticsOn = on
        settingsChanged()
        if on { feedback.haptic(.medium) }
    }

    func resetGame() {
        state = GameState.newGame()
        activeShift = nil
        showsTown = false
        visitingFriend = nil
        showsFarm = false
        showsZoo = false
        flights.removeAll()
        scrubs.removeAll()
        popupQueue.removeAll()
        pendingPopups.removeAll()
        actionOrigin = nil
        syncDisplayed()
        popup = nil
        feedback.apply(state.settings)
        persist()
        showToast(String(localized: "Nyt spil startet"), icon: "house.fill")
    }

    // MARK: - Toasts

    func showToast(_ text: String, icon: String = "sparkles") {
        toastTask?.cancel()
        toast = ToastMessage(icon: icon, text: text)
        // VoiceOver reads toasts out loud (they'd otherwise go by unseen).
        AccessibilityNotification.Announcement(text).post()
        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.4))
            guard !Task.isCancelled else { return }
            self?.toast = nil
        }
    }

    // MARK: - Saving

    /// Saves immediately (used when the app goes to the background).
    func saveNow() {
        state.lastPlayedAt = .now
        persist()
    }

    private func persist() {
        fillGuestQueue()
        saveService?.save(state)
    }

    /// Lets new guests take any free spots on the lawn (after the stove works, after a level-up …).
    @discardableResult
    private func fillGuestQueue(excluding guest: GuestID? = nil) -> [GuestVisit] {
        var generator = SystemRandomNumberGenerator()
        return state.inviteGuests(excluding: guest, using: &generator)
    }

    // MARK: - Private

    private func settingsChanged() {
        feedback.apply(state.settings)
        persist()
    }

    private func syncDisplayed() {
        displayedCoins = state.coins
        displayedXP = state.totalXP
    }

    private func presentPendingPopups() {
        let waiting = pendingPopups
        pendingPopups.removeAll()
        for kind in waiting {
            present(kind)
        }
    }

    /// Shows a popup once the flying coins and XP have landed (right away if nothing is flying).
    private func presentAfterRewards(_ kind: PopupKind) {
        if flights.isEmpty {
            present(kind)
        } else {
            pendingPopups.append(kind)
        }
    }

    private func show(_ kind: PopupKind) {
        popup = kind
        switch kind {
        case .levelUp, .roomComplete, .friendship, .jobLevelUp, .jobUnlocked, .friendLevel:
            feedback.play(.levelUp)
            feedback.haptic(.success)
        case .petArrived:
            feedback.play(.pet)
            feedback.haptic(.success)
        case .settings, .confirmReset, .repair, .unlockRoom, .choosePet, .shop, .kitchen, .cooking, .dishReady, .guest, .jobPlace,
             .garage, .friendsList, .tasks, .buyFarm, .buyZoo:
            break
        }
    }

    private func notEnoughCoins() {
        feedback.play(.error)
        feedback.haptic(.warning)
        showToast(String(localized: "Du har ikke mønter nok"), icon: "exclamationmark.circle.fill")
    }

    /// If the flight overlay is never shown (e.g. app backgrounded), make sure the HUD still catches up.
    private func scheduleSafetySync() {
        safetySyncTask?.cancel()
        safetySyncTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled, let self else { return }
            if !self.flights.isEmpty {
                self.flights.removeAll()
                self.syncDisplayed()
                self.presentPendingPopups()
            }
        }
    }
}

extension GameStore {
    /// A store with no persistence, for SwiftUI previews.
    static func preview() -> GameStore {
        GameStore(saveService: nil)
    }
}
