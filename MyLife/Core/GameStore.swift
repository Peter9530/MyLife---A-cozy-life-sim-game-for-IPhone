import SwiftUI
import Observation

/// Which popup is on screen.
enum PopupKind: Equatable, Identifiable {
    case settings
    case levelUp(level: Int)
    case confirmReset

    var id: String {
        switch self {
        case .settings: "settings"
        case .levelUp(let level): "levelUp-\(level)"
        case .confirmReset: "confirmReset"
        }
    }

    var dismissesOnBackgroundTap: Bool {
        switch self {
        case .settings, .confirmReset: true
        case .levelUp: false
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
    private(set) var toast: ToastMessage?
    private(set) var flights: [RewardFlight] = []
    var showsDesignGallery = false

    /// Window-space centers of the HUD's coin icon and level star (reported by the HUD).
    var coinTarget = CGPoint(x: 330, y: 70)
    var xpTarget = CGPoint(x: 44, y: 70)

    private let saveService: SaveService?
    private let feedback: any FeedbackPlaying
    @ObservationIgnored private var toastTask: Task<Void, Never>?
    @ObservationIgnored private var safetySyncTask: Task<Void, Never>?
    @ObservationIgnored private var pendingLevelUp: Int?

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
    }

    // MARK: - Derived values

    var displayedProgress: LevelProgress {
        Progression.progress(forTotalXP: displayedXP)
    }

    var houseSnapshot: HouseSnapshot {
        HouseSnapshot(
            unlockedRooms: state.unlockedRooms,
            level: state.level,
            showsWelcomeGift: !state.flags.contains(.welcomeGiftClaimed)
        )
    }

    /// The small next step shown under the HUD, so there's always something to aim for.
    var nextGoal: NextGoal {
        if !state.flags.contains(.welcomeGiftClaimed) {
            return NextGoal(icon: "gift.fill", text: String(localized: "Åbn din velkomstgave i stuen"))
        }
        let level = state.level
        let upcoming = RoomID.allCases
            .filter { !state.unlockedRooms.contains($0) && $0.unlockLevel > level }
            .min { $0.unlockLevel < $1.unlockLevel }
        if let room = upcoming {
            let name = String(localized: room.displayName)
            return NextGoal(icon: "lock.open.fill", text: String(localized: "Nå niveau \(room.unlockLevel) for at åbne \(name)"))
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
            pendingLevelUp = result.newLevel
        }
        guard let origin else {
            syncDisplayed()
            presentPendingLevelUp()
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
            feedback.play(.error)
            feedback.haptic(.warning)
            showToast(String(localized: "Du har ikke mønter nok"), icon: "exclamationmark.circle.fill")
            return false
        }
        displayedCoins = state.coins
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
            presentPendingLevelUp()
        }
    }

    // MARK: - House

    func handle(_ event: HouseSceneEvent) {
        switch event {
        case .tappedWelcomeGift(let point):
            claimWelcomeGift(from: point)
        case .tappedRoom(let room):
            feedback.haptic(.selection)
            let name = String(localized: room.displayName)
            showToast(String(localized: "\(name) trænger til en kærlig hånd"), icon: "paintbrush.fill")
        case .tappedLockedRoom(let room):
            feedback.play(.error)
            feedback.haptic(.warning)
            let name = String(localized: room.displayName)
            showToast(String(localized: "\(name) låses op på niveau \(room.unlockLevel)"), icon: "lock.fill")
        }
    }

    func claimWelcomeGift(from point: CGPoint?) {
        guard !state.flags.contains(.welcomeGiftClaimed) else { return }
        state.flags.insert(.welcomeGiftClaimed)
        feedback.haptic(.medium)
        grant(GameBalance.welcomeGift, from: point)
    }

    // MARK: - Menus

    func openSettings() {
        popup = .settings
    }

    func dismissPopup() {
        popup = nil
    }

    func showComingSoon(_ feature: LocalizedStringResource) {
        feedback.haptic(.selection)
        let name = String(localized: feature)
        showToast(String(localized: "\(name) åbner snart"), icon: "sparkles")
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
        flights.removeAll()
        pendingLevelUp = nil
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
        saveService?.save(state)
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

    private func presentPendingLevelUp() {
        guard let level = pendingLevelUp else { return }
        pendingLevelUp = nil
        popup = .levelUp(level: level)
        feedback.play(.levelUp)
        feedback.haptic(.success)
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
                self.presentPendingLevelUp()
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
