import Foundation

/// A simulated "online" friend with their own home. Visit once a day to help tidy up and
/// bring a gift they like; close friends give the player a unique decoration.
enum FriendID: String, Codable, CaseIterable, Sendable, Identifiable, CodingKeyRepresentable {
    case sofie, viktor, maja, elias, nora

    var id: String { rawValue }

    var name: LocalizedStringResource {
        switch self {
        case .sofie: "Sofie"
        case .viktor: "Viktor"
        case .maja: "Maja"
        case .elias: "Elias"
        case .nora: "Nora"
        }
    }

    /// Their player handle, so they feel like other players.
    var handle: String {
        switch self {
        case .sofie: "@sofie.hygger"
        case .viktor: "@viktor_bager"
        case .maja: "@majas.have"
        case .elias: "@elias.og.kat"
        case .nora: "@nora_neglelak"
        }
    }

    /// Their (simulated) player level.
    var playerLevel: Int {
        switch self {
        case .sofie: 14
        case .viktor: 9
        case .maja: 22
        case .elias: 31
        case .nora: 40
        }
    }

    /// The player's level needed to befriend them.
    var unlockLevel: Int {
        switch self {
        case .sofie: 5
        case .viktor: 7
        case .maja: 9
        case .elias: 12
        case .nora: 15
        }
    }

    var pet: PetKind {
        switch self {
        case .sofie: .cat
        case .viktor: .dog
        case .maja: .rabbit
        case .elias: .cat
        case .nora: .guineaPig
        }
    }

    /// Which room of their home the visit shows (the room their own gift belongs in).
    var room: RoomID {
        switch self {
        case .sofie: .livingRoom
        case .viktor: .kitchen
        case .maja: .bathroom
        case .elias: .bedroom
        case .nora: .garden
        }
    }

    /// The decorations on show in their home: the shop's for that room, plus their own gift if it fits.
    var homeDecor: [DecorID] {
        DecorID.allCases.filter { decor in
            decor.room == room && (decor.giftFrom == nil || decor.giftFrom == self)
        }
    }

    static func title(level: Int) -> LocalizedStringResource {
        switch level {
        case ...0: "Ny ven"
        case 1: "God ven"
        case 2: "Nær ven"
        default: "Bedste ven"
        }
    }

    /// The gift they love most.
    var likes: IngredientID {
        switch self {
        case .sofie: .honey
        case .viktor: .flour
        case .maja: .apple
        case .elias: .cheese
        case .nora: .milk
        }
    }

    /// The unique decoration they give a best friend.
    var gift: DecorID {
        switch self {
        case .sofie: .gramophone
        case .viktor: .copperPans
        case .maja: .rubberDuck
        case .elias: .fairyLights
        case .nora: .birdhouse
        }
    }

    var greeting: LocalizedStringResource {
        switch self {
        case .sofie: "Hej! Sæt dig, jeg har lige lavet te."
        case .viktor: "Velkommen! Undskyld rodet, jeg har bagt hele dagen."
        case .maja: "Hvor er det dejligt, at du kom forbi!"
        case .elias: "Hej med dig! Katten har vist leget lidt for vildt."
        case .nora: "Hej! Kig dig bare omkring."
        }
    }
}

/// How the player gets on with a friend (saved).
struct FriendProgress: Codable, Equatable, Sendable {
    var hearts = 0
    /// Day numbers (`GameDay`) of the last chore and gift, so each happens once a day.
    var lastChoreDay: Int?
    var lastGiftDay: Int?

    init(hearts: Int = 0, lastChoreDay: Int? = nil, lastGiftDay: Int? = nil) {
        self.hearts = hearts
        self.lastChoreDay = lastChoreDay
        self.lastGiftDay = lastGiftDay
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        hearts = max(0, (try? container.decodeIfPresent(Int.self, forKey: .hearts)) ?? 0)
        lastChoreDay = (try? container.decodeIfPresent(Int.self, forKey: .lastChoreDay)) ?? nil
        lastGiftDay = (try? container.decodeIfPresent(Int.self, forKey: .lastGiftDay)) ?? nil
    }
}

/// Calendar days as plain numbers, so "once a day" is easy to save and test.
enum GameDay {
    private static let origin = Date(timeIntervalSinceReferenceDate: 0)

    static func number(for date: Date, calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: origin)
        let day = calendar.startOfDay(for: date)
        return calendar.dateComponents([.day], from: start, to: day).day ?? 0
    }
}

enum FriendStatus: Equatable, Sendable {
    case needsLevel(Int)
    case available
}

/// What a visit action gave.
struct FriendOutcome: Equatable, Sendable {
    var reward: Reward
    /// The friendship level reached, if this heart raised it.
    var newLevel: Int?
    /// The unique decoration received (at the top level).
    var giftedDecor: DecorID?
}

extension GameState {

    func progress(with friend: FriendID) -> FriendProgress {
        friends[friend] ?? FriendProgress()
    }

    func friendStatus(_ friend: FriendID) -> FriendStatus {
        level < friend.unlockLevel ? .needsLevel(friend.unlockLevel) : .available
    }

    func friendLevel(_ friend: FriendID) -> Int {
        GameBalance.friendLevel(hearts: progress(with: friend).hearts)
    }

    func canDoChore(for friend: FriendID, today: Int) -> Bool {
        friendStatus(friend) == .available && progress(with: friend).lastChoreDay != today
    }

    func canGiveGift(to friend: FriendID, today: Int) -> Bool {
        friendStatus(friend) == .available && progress(with: friend).lastGiftDay != today
    }

    /// Tidied up at a friend's home: pay, and one heart. Once a day.
    mutating func doChore(for friend: FriendID, today: Int) -> FriendOutcome? {
        guard canDoChore(for: friend, today: today) else { return nil }
        let reward = GameBalance.choreReward(friendLevel: friendLevel(friend))
        friends[friend, default: FriendProgress()].lastChoreDay = today
        return addHeart(to: friend, reward: reward)
    }

    /// Gives one of the friend's favourite ingredient from the pantry: one heart. Once a day.
    mutating func giveGift(to friend: FriendID, today: Int) -> FriendOutcome? {
        guard canGiveGift(to: friend, today: today), count(of: friend.likes) > 0 else { return nil }
        let left = count(of: friend.likes) - 1
        ingredients[friend.likes] = left > 0 ? left : nil
        friends[friend, default: FriendProgress()].lastGiftDay = today
        return addHeart(to: friend, reward: GameBalance.friendGiftReward)
    }

    private mutating func addHeart(to friend: FriendID, reward: Reward) -> FriendOutcome {
        let before = friendLevel(friend)
        friends[friend, default: FriendProgress()].hearts += 1
        let after = friendLevel(friend)
        guard after > before else { return FriendOutcome(reward: reward) }

        var total = reward + GameBalance.friendLevelGift(level: after)
        var decor: DecorID?
        if after >= GameBalance.maxFriendLevel && !ownedDecor.contains(friend.gift) {
            ownedDecor.insert(friend.gift)
            decor = friend.gift
            total = total + Reward(xp: GameBalance.decorXP(friend.gift))
        }
        return FriendOutcome(reward: total, newLevel: after, giftedDecor: decor)
    }
}
