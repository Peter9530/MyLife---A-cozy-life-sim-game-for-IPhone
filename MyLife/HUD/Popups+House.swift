import SwiftUI

/// "Repair the sofa?" — shows the price and the XP it gives.
struct RepairPopup: View {
    let object: HouseObjectID
    @Environment(GameStore.self) private var store

    var body: some View {
        let cost = GameBalance.repairCost(for: object)
        let name = String(localized: object.displayName)
        let definite = String(localized: object.definiteName)
        PopupCard(title: "\(name)", onClose: { store.dismissPopup() }) {
            BigIcon(systemImage: object.icon, top: Palette.peach, bottom: Palette.coral)

            Text("Sæt \(definite) i stand.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)

            RewardChips(reward: GameBalance.repairReward(for: object))

            PriceButton(title: "Reparér", systemImage: "hammer.fill", cost: cost, coins: store.state.coins) {
                store.repair(object)
            }
        }
    }
}

/// "Open the bathroom?" — take the boards off a room the player has unlocked by level.
struct UnlockRoomPopup: View {
    let room: RoomID
    @Environment(GameStore.self) private var store

    var body: some View {
        let cost = GameBalance.unlockCost(for: room)
        let name = String(localized: room.displayName)
        let definite = String(localized: room.definiteName)
        PopupCard(title: "\(name)", onClose: { store.dismissPopup() }) {
            BigIcon(systemImage: room.icon, top: Palette.lavender, bottom: Palette.lavenderDeep)

            Text("Fjern brædderne og åbn \(definite).")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)

            let reward = GameBalance.unlockReward(for: room)
            if !reward.isEmpty {
                RewardChips(reward: reward)
            }

            PriceButton(title: "Åbn", systemImage: "lock.open.fill", cost: cost, coins: store.state.coins) {
                store.unlockRoom(room)
            }
        }
    }
}

/// Celebration when the last object in a room is repaired. The bonus is already on its way to the HUD.
struct RoomCompletePopup: View {
    let room: RoomID
    @Environment(GameStore.self) private var store
    @State private var appeared = false

    var body: some View {
        PopupCard(title: nil, onClose: nil) {
            ZStack {
                SunburstView()
                    .frame(width: 260, height: 260)
                BigIcon(systemImage: room.icon, top: Palette.mint, bottom: Palette.mintDeep, size: 110)
            }
            .frame(height: 150)
            .scaleEffect(appeared ? 1 : 0.3)
            .rotationEffect(.degrees(appeared ? 0 : -20))

            Text(room.completedTitle)
                .font(.mlTitle)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)
            Text("Din bonus:")
                .font(.mlCaption)
                .foregroundStyle(Palette.cocoaSoft)
            RewardChips(reward: GameBalance.completionBonus(for: room))

            Button("Hyggeligt!") {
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

// MARK: - Pieces

/// Large round icon at the top of a popup.
private struct BigIcon: View {
    let systemImage: String
    let top: Color
    let bottom: Color
    var size: CGFloat = 92

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.42, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Circle().fill(LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)))
            .overlay(Circle().strokeBorder(.white, lineWidth: 4))
            .cozyShadow(.small)
            .accessibilityHidden(true)
    }
}

/// "+55 XP" / "+120 coins" chips.
struct RewardChips: View {
    let reward: Reward

    var body: some View {
        HStack(spacing: Spacing.s) {
            if reward.coins > 0 {
                chip {
                    CoinIcon(size: 24)
                    Text("+\(reward.coins)")
                }
            }
            if reward.xp > 0 {
                chip {
                    XPIcon(size: 24)
                    Text("+\(reward.xp) XP")
                }
            }
        }
    }

    private func chip<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        HStack(spacing: Spacing.xs) {
            content()
        }
        .font(.mlHeadline)
        .foregroundStyle(Palette.cocoa)
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.xs)
        .background(Capsule().fill(.white))
        .overlay(Capsule().strokeBorder(Palette.creamDeep, lineWidth: 2))
    }
}

/// Green buy button with the price; disabled with a hint when the player is short of coins.
private struct PriceButton: View {
    let title: LocalizedStringKey
    let systemImage: String
    let cost: Int
    let coins: Int
    let action: () -> Void

    var body: some View {
        let canAfford = coins >= cost
        VStack(spacing: Spacing.s) {
            Button(action: action) {
                HStack(spacing: Spacing.s) {
                    Image(systemName: systemImage)
                    Text(title)
                    Spacer(minLength: Spacing.xs)
                    CoinIcon(size: 26)
                    Text(cost, format: .number)
                        .monospacedDigit()
                }
            }
            .buttonStyle(.cozy(.success, fullWidth: true))
            .disabled(!canAfford)

            if !canAfford {
                Text("Du mangler \(cost - coins) mønter")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.coralDeep)
            }
        }
    }
}
