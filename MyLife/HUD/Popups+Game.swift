import SwiftUI

/// Shows whichever popup the store asks for, over a dimmed background.
struct PopupHost: View {
    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let popup = store.popup {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if popup.dismissesOnBackgroundTap { store.dismissPopup() }
                    }
                    .transition(.opacity)

                content(for: popup)
                    .id(popup.id)
                    .transition(.pop(reduceMotion: reduceMotion))
            }
        }
        .animation(.cozyBounce, value: store.popup)
    }

    @ViewBuilder
    private func content(for popup: PopupKind) -> some View {
        switch popup {
        case .settings:
            SettingsPopup()
        case .levelUp(let level):
            LevelUpPopup(level: level)
        case .confirmReset:
            ResetConfirmPopup()
        case .repair(let object):
            RepairPopup(object: object)
        case .unlockRoom(let room):
            UnlockRoomPopup(room: room)
        case .roomComplete(let room):
            RoomCompletePopup(room: room)
        case .choosePet:
            ChoosePetPopup()
        case .petArrived(let pet):
            PetArrivedPopup(pet: pet)
        case .shop:
            ShopPopup()
        case .kitchen:
            KitchenPopup()
        case .cooking(let recipe):
            CookingPopup(recipe: recipe)
        case .dishReady(let recipe, let stars):
            DishReadyPopup(recipe: recipe, stars: stars)
        case .guest(let guest):
            GuestPopup(guest: guest)
        case .friendship(let guest, let level):
            FriendshipPopup(guest: guest, level: level)
        case .jobPlace(let job):
            JobPlacePopup(job: job)
        case .garage:
            GaragePopup()
        case .jobLevelUp(let job, let level):
            JobLevelUpPopup(job: job, level: level)
        case .jobUnlocked(let job):
            JobUnlockedPopup(job: job)
        case .friendsList:
            FriendsListPopup()
        case .friendLevel(let friend, let level):
            FriendLevelPopup(friend: friend, level: level)
        case .tasks:
            TasksPopup()
        case .buyFarm:
            BuyFarmPopup()
        case .buyZoo:
            BuyZooPopup()
        }
    }
}

struct SettingsPopup: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        PopupCard(title: "Indstillinger", onClose: { store.dismissPopup() }) {
            VStack(spacing: Spacing.m) {
                SettingRow(icon: "speaker.wave.2.fill", title: "Lyd", tint: Palette.skyDeep,
                           isOn: store.state.settings.soundOn) { store.setSound($0) }
                SettingRow(icon: "music.note", title: "Musik", tint: Palette.lavenderDeep,
                           isOn: store.state.settings.musicOn) { store.setMusic($0) }
                SettingRow(icon: "hand.tap.fill", title: "Vibration", tint: Palette.mintDeep,
                           isOn: store.state.settings.hapticsOn) { store.setHaptics($0) }
            }

            Button("Start forfra") {
                store.popup = .confirmReset
            }
            .buttonStyle(.cozy(.secondary, fullWidth: true))

            #if DEBUG
            Button("Designsystem") {
                store.dismissPopup()
                store.showsDesignGallery = true
            }
            .buttonStyle(.cozy(.gold, fullWidth: true))
            #endif

            Text("Version \(AppInfo.versionString)")
                .font(.mlCaption)
                .foregroundStyle(Palette.cocoaSoft)
        }
    }
}

private struct SettingRow: View {
    let icon: String
    let title: LocalizedStringKey
    let tint: Color
    let isOn: Bool
    let onChange: (Bool) -> Void

    var body: some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(Circle().fill(tint))
            Text(title)
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
            Spacer()
            CozyToggle(isOn: isOn, action: onChange)
                .accessibilityLabel(Text(title))
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.s)
        .background(RoundedRectangle(cornerRadius: Radius.m, style: .continuous).fill(.white))
    }
}

struct LevelUpPopup: View {
    let level: Int
    @Environment(GameStore.self) private var store
    @State private var appeared = false

    var body: some View {
        PopupCard(title: nil, onClose: nil) {
            ZStack {
                SunburstView()
                    .frame(width: 260, height: 260)
                Image(systemName: "star.fill")
                    .font(.system(size: 112, weight: .black))
                    .foregroundStyle(LinearGradient(colors: [Palette.butter, Palette.gold], startPoint: .top, endPoint: .bottom))
                    .shadow(color: Palette.goldDeep, radius: 0, x: 0, y: 4)
                Text(level, format: .number)
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: Palette.goldDeep, radius: 0, x: 0, y: 2)
                    .offset(y: 4)
            }
            .frame(height: 150)
            .scaleEffect(appeared ? 1 : 0.3)
            .rotationEffect(.degrees(appeared ? 0 : -25))

            Text("Niveau \(level)!")
                .font(.mlDisplay)
                .foregroundStyle(Palette.cocoa)
            Text("Dit hjem bliver hyggeligere og hyggeligere.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoaSoft)
                .multilineTextAlignment(.center)

            let unlocks = GameBalance.unlocks(atLevel: level)
            if !unlocks.isEmpty {
                VStack(spacing: Spacing.s) {
                    Text("Nyt:")
                        .font(.mlCaption)
                        .foregroundStyle(Palette.cocoaSoft)
                    ForEach(Array(unlocks.enumerated()), id: \.offset) { _, unlock in
                        HStack(spacing: Spacing.s) {
                            Image(systemName: unlock.icon)
                                .foregroundStyle(Palette.mintDeep)
                            Text(unlock.title)
                                .font(.mlHeadline)
                                .foregroundStyle(Palette.cocoa)
                        }
                        .padding(.horizontal, Spacing.l)
                        .padding(.vertical, Spacing.s)
                        .background(Capsule().fill(.white))
                    }
                }
            }

            Button("Fedt!") {
                store.dismissPopup()
            }
            .buttonStyle(.cozy(.gold, fullWidth: true))
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.55).delay(0.05)) {
                appeared = true
            }
        }
    }
}

struct ResetConfirmPopup: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        PopupCard(title: "Start forfra?", onClose: { store.dismissPopup() }) {
            Image(systemName: "house.fill")
                .font(.system(size: 54, weight: .bold))
                .foregroundStyle(Palette.peach)
            Text("Alt dit fremskridt bliver slettet. Er du sikker?")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)
            HStack(spacing: Spacing.m) {
                Button("Annuller") {
                    store.dismissPopup()
                }
                .buttonStyle(.cozy(.secondary, fullWidth: true))
                Button("Slet") {
                    store.resetGame()
                }
                .buttonStyle(.cozy(.primary, fullWidth: true))
            }
        }
    }
}

enum AppInfo {
    static var versionString: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(version) (\(build))"
    }
}
