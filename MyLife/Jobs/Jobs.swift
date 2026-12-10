import Foundation

/// A job the player can take shifts in. Each shift is three customers who each want a
/// specific design; the player copies it and is paid by how close it came.
enum JobID: String, Codable, CaseIterable, Sendable, Identifiable, CodingKeyRepresentable {
    case nails, makeup

    var id: String { rawValue }

    var displayName: LocalizedStringResource {
        switch self {
        case .nails: "Neglesalon"
        case .makeup: "Makeup-studie"
        }
    }

    var icon: String {
        switch self {
        case .nails: "hand.raised.fill"
        case .makeup: "paintbrush.pointed.fill"
        }
    }
}

/// Polish, eyeshadow and lipstick colours (shared by both jobs).
enum BeautyColor: String, Codable, CaseIterable, Sendable, Identifiable {
    case coral, rose, sky, mint, lavender, butter, gold, cocoa

    var id: String { rawValue }

    var displayName: LocalizedStringResource {
        switch self {
        case .coral: "Koral"
        case .rose: "Rosa"
        case .sky: "Himmelblå"
        case .mint: "Mint"
        case .lavender: "Lavendel"
        case .butter: "Citron"
        case .gold: "Guld"
        case .cocoa: "Kakao"
        }
    }

    var hex: UInt32 {
        switch self {
        case .coral: 0xFF6F61
        case .rose: 0xFF9EC0
        case .sky: 0x6BB8F0
        case .mint: 0x5CCFA6
        case .lavender: 0xA98BE8
        case .butter: 0xFFE066
        case .gold: 0xE8B52E
        case .cocoa: 0x8A5A44
        }
    }
}

/// Decorations painted on a nail (or stuck on a cheek as makeup).
enum NailArt: String, Codable, CaseIterable, Sendable, Identifiable {
    case dots, heart, stripe, tip, star

    var id: String { rawValue }

    var displayName: LocalizedStringResource {
        switch self {
        case .dots: "Prikker"
        case .heart: "Hjerte"
        case .stripe: "Stribe"
        case .tip: "Fransk spids"
        case .star: "Stjerne"
        }
    }

    /// Arts that work as a sticker on the cheek.
    var isSticker: Bool { self == .heart || self == .star }
}

/// Which nails carry the art in a customer's wish.
enum ArtPlacement: CaseIterable, Sendable {
    case all
    /// Only the ring finger.
    case accent
    /// Thumb, middle finger and little finger.
    case alternate

    func includes(nail index: Int) -> Bool {
        switch self {
        case .all: true
        case .accent: index == 3
        case .alternate: index.isMultiple(of: 2)
        }
    }
}

/// Five nails, thumb first: each may have a colour and an art.
struct NailDesign: Equatable, Sendable {
    static let nailCount = 5

    var colors: [BeautyColor?] = Array(repeating: nil, count: nailCount)
    var arts: [NailArt?] = Array(repeating: nil, count: nailCount)

    static func wish(color: BeautyColor, art: NailArt?, placement: ArtPlacement) -> NailDesign {
        var design = NailDesign()
        for index in 0..<nailCount {
            design.colors[index] = color
            if let art, placement.includes(nail: index) { design.arts[index] = art }
        }
        return design
    }
}

/// A made-up face: eyeshadow, lipstick, blush and an optional cheek sticker.
struct MakeupLook: Equatable, Sendable {
    var eyes: BeautyColor?
    var lips: BeautyColor?
    var blush = false
    var sticker: NailArt?
}

/// What a customer wants.
enum JobOrder: Equatable, Sendable {
    case nails(NailDesign)
    case makeup(MakeupLook)
}

struct JobCustomer: Equatable, Sendable, Identifiable {
    var guest: GuestID
    var order: JobOrder

    var id: GuestID { guest }
}

/// A shift in progress (not saved: closing the app mid-shift just ends it).
struct JobShift: Equatable, Sendable {
    var job: JobID
    var customers: [JobCustomer]
    /// Stars for each finished customer, in order.
    var stars: [Int] = []

    var currentIndex: Int { stars.count }
    var current: JobCustomer? { currentIndex < customers.count ? customers[currentIndex] : nil }
    var isFinished: Bool { stars.count >= customers.count }
}

/// Whether a job can be worked right now.
enum JobStatus: Equatable, Sendable {
    case needsLevel(Int)
    /// Another job must reach a job level first (makeup needs the nail salon).
    case needsJob(JobID, level: Int)
    case available
}

/// What finishing a shift gave.
struct ShiftOutcome: Equatable, Sendable {
    var reward: Reward
    /// The job level reached, if this shift raised it.
    var newJobLevel: Int?
    /// A job that opened because of this shift.
    var unlockedJob: JobID?
}

/// Scoring a copied design against the wish. Pure functions, so they can be tested.
enum JobScoring {

    /// Points for a nail job: one for each right colour, one for each right art (or rightly bare nail).
    static func points(_ result: NailDesign, wish: NailDesign) -> (points: Int, max: Int) {
        var points = 0
        for index in 0..<NailDesign.nailCount {
            if result.colors[index] == wish.colors[index] { points += 1 }
            if result.arts[index] == wish.arts[index] { points += 1 }
        }
        return (points, NailDesign.nailCount * 2)
    }

    /// Points for a makeup job: eyes and lips count double.
    static func points(_ result: MakeupLook, wish: MakeupLook) -> (points: Int, max: Int) {
        var points = 0
        if result.eyes == wish.eyes { points += 2 }
        if result.lips == wish.lips { points += 2 }
        if result.blush == wish.blush { points += 1 }
        if result.sticker == wish.sticker { points += 1 }
        return (points, 6)
    }

    /// 3 stars for a perfect copy, 2 from 60 %, otherwise 1.
    static func stars(points: Int, max: Int) -> Int {
        guard max > 0 else { return 2 }
        if points >= max { return 3 }
        if points * 5 >= max * 3 { return 2 }
        return 1
    }
}

extension GameState {

    func shifts(in job: JobID) -> Int {
        jobShifts[job] ?? 0
    }

    func jobLevel(_ job: JobID) -> Int {
        GameBalance.jobLevel(shifts: shifts(in: job))
    }

    func jobStatus(_ job: JobID) -> JobStatus {
        let needed = GameBalance.jobUnlockLevel(job)
        if level < needed { return .needsLevel(needed) }
        if let prerequisite = GameBalance.jobPrerequisite(job), jobLevel(prerequisite.job) < prerequisite.level {
            return .needsJob(prerequisite.job, level: prerequisite.level)
        }
        return .available
    }

    /// Colours and arts the player has learned in a job.
    func colors(in job: JobID) -> [BeautyColor] {
        let level = jobLevel(job)
        return BeautyColor.allCases.filter { GameBalance.colorJobLevel($0) <= level }
    }

    func arts(in job: JobID) -> [NailArt] {
        let level = jobLevel(job)
        return NailArt.allCases.filter { GameBalance.artJobLevel($0) <= level && (job == .nails || $0.isSticker) }
    }

    /// Starts a shift with customers wishing for designs the player has learned. Nil if the job is locked.
    func makeShift<R: RandomNumberGenerator>(_ job: JobID, using generator: inout R) -> JobShift? {
        guard jobStatus(job) == .available else { return nil }
        let colors = colors(in: job)
        let arts = arts(in: job)
        let placements: [ArtPlacement] = jobLevel(job) >= 2 ? ArtPlacement.allCases : [.all, .accent]
        let guests = Array(GuestID.allCases.shuffled(using: &generator).prefix(GameBalance.customersPerShift))
        var customers: [JobCustomer] = []
        for guest in guests {
            let color = colors.randomElement(using: &generator) ?? .coral
            let withArt = Double.random(in: 0..<1, using: &generator) < GameBalance.artWishChance
            let art = withArt ? arts.randomElement(using: &generator) : nil
            switch job {
            case .nails:
                let placement = placements.randomElement(using: &generator) ?? .all
                customers.append(JobCustomer(guest: guest, order: .nails(.wish(color: color, art: art, placement: placement))))
            case .makeup:
                let lips = colors.randomElement(using: &generator) ?? .rose
                let blush = Bool.random(using: &generator)
                customers.append(JobCustomer(guest: guest, order: .makeup(MakeupLook(eyes: color, lips: lips, blush: blush, sticker: art))))
            }
        }
        return JobShift(job: job, customers: customers)
    }

    /// Pays a finished shift and counts it towards the job level. Nil if the shift isn't finished.
    mutating func finishShift(_ shift: JobShift) -> ShiftOutcome? {
        guard shift.isFinished, jobStatus(shift.job) == .available else { return nil }
        let jobLevelBefore = jobLevel(shift.job)
        let lockedBefore = JobID.allCases.filter { jobStatus($0) != .available }

        var reward = GameBalance.shiftBonus(shift.job, jobLevel: jobLevelBefore)
        for stars in shift.stars {
            reward = reward + GameBalance.customerPay(shift.job, jobLevel: jobLevelBefore, stars: stars)
        }
        jobShifts[shift.job, default: 0] += 1

        let jobLevelAfter = jobLevel(shift.job)
        let unlocked = lockedBefore.first { jobStatus($0) == .available }
        return ShiftOutcome(reward: reward,
                            newJobLevel: jobLevelAfter > jobLevelBefore ? jobLevelAfter : nil,
                            unlockedJob: unlocked)
    }
}

// MARK: - Tools

/// What the player's brush does when they tap a nail or a part of the face.
enum BeautyTool: Equatable, Sendable {
    case color(BeautyColor)
    case art(NailArt)
    case blush
    case eraser
}

/// Tappable parts of the face in the makeup job.
enum MakeupZone: Sendable {
    case eyes, cheeks, lips
}

extension NailDesign {

    /// The design after using `tool` on one nail. The eraser takes the art off first, then the polish.
    func applying(_ tool: BeautyTool, toNail index: Int) -> NailDesign {
        guard colors.indices.contains(index) else { return self }
        var design = self
        switch tool {
        case .color(let color):
            design.colors[index] = color
        case .art(let art):
            design.arts[index] = design.arts[index] == art ? nil : art
        case .eraser:
            if design.arts[index] != nil {
                design.arts[index] = nil
            } else {
                design.colors[index] = nil
            }
        case .blush:
            break
        }
        return design
    }
}

extension MakeupLook {

    /// The look after using `tool` on a part of the face.
    func applying(_ tool: BeautyTool, to zone: MakeupZone) -> MakeupLook {
        var look = self
        switch (tool, zone) {
        case (.color(let color), .eyes):
            look.eyes = color
        case (.color(let color), .lips):
            look.lips = color
        case (.blush, .cheeks):
            look.blush.toggle()
        case (.art(let art), .cheeks) where art.isSticker:
            look.sticker = look.sticker == art ? nil : art
        case (.eraser, .eyes):
            look.eyes = nil
        case (.eraser, .lips):
            look.lips = nil
        case (.eraser, .cheeks):
            if look.sticker != nil {
                look.sticker = nil
            } else {
                look.blush = false
            }
        default:
            break
        }
        return look
    }
}
