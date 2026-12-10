import SwiftUI

/// The always-visible game HUD: level & XP, coins, next goal and the menu bar.
struct HUDView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        VStack(spacing: Spacing.s) {
            HStack(alignment: .center) {
                LevelBadge(progress: store.displayedProgress) { frame in
                    store.xpTarget = CGPoint(x: frame.midX, y: frame.midY)
                }
                Spacer(minLength: Spacing.s)
                CurrencyBadge(amount: store.displayedCoins) { frame in
                    store.coinTarget = CGPoint(x: frame.midX, y: frame.midY)
                }
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.xs)

            let goal = store.nextGoal
            GoalChip(icon: goal.icon, text: goal.text)
                .padding(.horizontal, Spacing.xl)
                .animation(.cozyBounce, value: goal)

            Spacer()

            HStack(spacing: Spacing.m) {
                HUDButton(systemImage: "basket.fill", title: "Butik", top: Palette.mint, bottom: Palette.mintDeep) {
                    store.openShop()
                }
                HUDButton(systemImage: "checklist", title: "Opgaver", top: Palette.lavender, bottom: Palette.lavenderDeep,
                          badge: store.hasClaimableTasks) {
                    store.openTasks()
                }
                .animation(.cozyBounce, value: store.hasClaimableTasks)
                HUDButton(systemImage: "car.fill", title: "Kør", top: Palette.sky, bottom: Palette.skyDeep) {
                    store.openTown()
                }
                HUDButton(systemImage: "gearshape.fill", title: "Menu", top: Palette.peach, bottom: Palette.coral) {
                    store.openSettings()
                }
            }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.s)
            .background(
                RoundedRectangle(cornerRadius: Radius.xl, style: .continuous)
                    .fill(Palette.cream.opacity(0.92))
                    .overlay(RoundedRectangle(cornerRadius: Radius.xl, style: .continuous).strokeBorder(.white, lineWidth: 3))
                    .cozyShadow(.medium)
            )
            .padding(.bottom, Spacing.xs)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}
