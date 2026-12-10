import SwiftUI

/// The zoo is for sale (first visit on the town map).
struct BuyZooPopup: View {
    @Environment(GameStore.self) private var store
    @State private var buttonFrame: CGRect = .zero

    var body: some View {
        let price = GameBalance.zooPrice
        let coins = store.state.coins
        PopupCard(title: "Zoo'en er til salg", onClose: { store.dismissPopup() }) {
            Text(verbatim: "🐧🦒🐘")
                .font(.system(size: 56))
                .accessibilityHidden(true)

            Text("Pingvinerne bor der allerede. Køb flere dyr, og giv dem mad, så de er glade. Glade dyr lokker flere gæster, og deres billetpenge samler sig i billetkassen.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)

            RewardChips(reward: GameBalance.zooPurchaseReward)

            Button {
                let origin = buttonFrame == .zero ? nil : CGPoint(x: buttonFrame.midX, y: buttonFrame.midY)
                store.buyZoo(from: origin)
            } label: {
                HStack(spacing: Spacing.s) {
                    Image(systemName: "pawprint.fill")
                    Text("Køb zoo'en")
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
