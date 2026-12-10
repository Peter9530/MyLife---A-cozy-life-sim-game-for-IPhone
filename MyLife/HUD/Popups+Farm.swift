import SwiftUI

/// The farm is for sale (first visit on the town map).
struct BuyFarmPopup: View {
    @Environment(GameStore.self) private var store
    @State private var buttonFrame: CGRect = .zero

    var body: some View {
        let price = GameBalance.farmPrice
        let coins = store.state.coins
        PopupCard(title: "Gården er til salg", onClose: { store.dismissPopup() }) {
            Text(verbatim: "🌾🐔🍎")
                .font(.system(size: 56))
                .accessibilityHidden(true)

            Text("Dyrk hvede, tomater, kartofler og æbler, og pas høns, en ko og bier. Høsten kommer i dit spisekammer, og resten kan sælges.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)

            RewardChips(reward: GameBalance.farmPurchaseReward)

            Button {
                let origin = buttonFrame == .zero ? nil : CGPoint(x: buttonFrame.midX, y: buttonFrame.midY)
                store.buyFarm(from: origin)
            } label: {
                HStack(spacing: Spacing.s) {
                    Image(systemName: "leaf.fill")
                    Text("Køb gården")
                    Spacer(minLength: Spacing.xs)
                    CoinIcon(size: 26)
                    Text(price, format: .number)
                        .monospacedDigit()
                }
            }
            .buttonStyle(.cozy(.success, fullWidth: true))
            .disabled(coins < price)
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .global)
            } action: { frame in
                buttonFrame = frame
            }

            if coins < price {
                Text("Du mangler \(price - coins) mønter")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.coralDeep)
            }
        }
    }
}
