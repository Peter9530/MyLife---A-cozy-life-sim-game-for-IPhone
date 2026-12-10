import SwiftUI

/// A waiting guest: who they are, how close a friend they are, and the dish they wish for.
struct GuestPopup: View {
    let guest: GuestID
    @Environment(GameStore.self) private var store

    var body: some View {
        let name = String(localized: guest.name)
        let state = store.state
        PopupCard(title: "\(name)", onClose: { store.dismissPopup() }) {
            GuestPortrait(guest: guest, height: 116)

            FriendshipHearts(serves: state.serves(of: guest))

            if let visit = state.visit(of: guest) {
                WishCard(recipe: visit.wish)

                VStack(spacing: Spacing.xs) {
                    Text("Betaler op til:")
                        .font(.mlCaption)
                        .foregroundStyle(Palette.cocoaSoft)
                    RewardChips(reward: GameBalance.guestReward(visit.wish, stars: 3))
                }

                action(for: visit, state: state)
            }
        }
    }

    @ViewBuilder
    private func action(for visit: GuestVisit, state: GameState) -> some View {
        switch state.cookStatus(for: visit.wish) {
        case .ready:
            Button {
                store.cookForGuest(guest)
            } label: {
                Label("Lav retten", systemImage: "frying.pan.fill")
            }
            .buttonStyle(.cozy(.success, fullWidth: true))
        case .missing:
            let price = state.priceOfMissing(for: visit.wish)
            VStack(spacing: Spacing.s) {
                Button {
                    store.cookForGuest(guest)
                } label: {
                    HStack(spacing: Spacing.s) {
                        Image(systemName: "basket.fill")
                        Text("Køb og lav")
                        Spacer(minLength: Spacing.xs)
                        CoinIcon(size: 26)
                        Text(price, format: .number)
                            .monospacedDigit()
                    }
                }
                .buttonStyle(.cozy(.success, fullWidth: true))
                .disabled(state.coins < price)

                if state.coins < price {
                    Text("Du mangler \(price - state.coins) mønter")
                        .font(.mlCaption)
                        .foregroundStyle(Palette.coralDeep)
                }
            }
        case .locked(let level):
            Text("Kræver niveau \(level)")
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoaSoft)
        case .needsStove:
            EmptyView()
        }
    }
}

/// A guest reached a new friendship level and brought a gift (already on its way to the HUD).
struct FriendshipPopup: View {
    let guest: GuestID
    let level: Int
    @Environment(GameStore.self) private var store
    @State private var appeared = false

    var body: some View {
        let name = String(localized: guest.name)
        let gifts = GameBalance.friendshipGiftIngredients(for: guest)
        PopupCard(title: nil, onClose: nil) {
            ZStack {
                SunburstView()
                    .frame(width: 240, height: 240)
                GuestPortrait(guest: guest, height: 120)
            }
            .frame(height: 140)
            .scaleEffect(appeared ? 1 : 0.3)

            FriendshipHearts(serves: GameBalance.friendshipThresholds[min(max(level, 1), GameBalance.maxFriendshipLevel) - 1],
                             showsProgress: false)

            Text(Friendship.title(level: level))
                .font(.mlTitle)
                .foregroundStyle(Palette.cocoa)
            Text("\(name) har en gave til dig:")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoaSoft)
                .multilineTextAlignment(.center)

            RewardChips(reward: GameBalance.friendshipGift(level: level))
            if !gifts.isEmpty {
                HStack(spacing: Spacing.s) {
                    ForEach(IngredientID.allCases.filter { gifts[$0] != nil }) { ingredient in
                        Text(verbatim: "\(ingredient.emoji) ×\(gifts[ingredient] ?? 0)")
                            .font(.mlHeadline)
                            .foregroundStyle(Palette.cocoa)
                            .padding(.horizontal, Spacing.s)
                            .padding(.vertical, Spacing.xxs)
                            .background(Capsule().fill(.white))
                    }
                }
            }

            Button("Tak!") {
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

/// The dish a guest wishes for, in a speech-bubble card.
private struct WishCard: View {
    let recipe: RecipeID

    var body: some View {
        HStack(spacing: Spacing.m) {
            Text(verbatim: recipe.emoji)
                .font(.system(size: 40))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Ønsker sig")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoaSoft)
                Text(recipe.displayName)
                    .font(.mlTitle)
                    .foregroundStyle(Palette.cocoa)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Spacing.l)
        .padding(.vertical, Spacing.m)
        .background(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).strokeBorder(Palette.peach, lineWidth: 3))
        .accessibilityElement(children: .combine)
    }
}

/// One heart per friendship level, with the level's name and how far it is to the next.
struct FriendshipHearts: View {
    let serves: Int
    var showsProgress = true

    var body: some View {
        let level = GameBalance.friendshipLevel(serves: serves)
        VStack(spacing: Spacing.xxs) {
            HStack(spacing: Spacing.xs) {
                ForEach(Array(1...GameBalance.maxFriendshipLevel), id: \.self) { index in
                    Image(systemName: index <= level ? "heart.fill" : "heart")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(index <= level ? Palette.coral : Palette.sand)
                }
            }
            if showsProgress {
                Text(Friendship.title(level: level))
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoa)
                if let left = GameBalance.servesToNextFriendshipLevel(serves: serves) {
                    Text("\(left) besøg til næste hjerte")
                        .font(.mlCaption)
                        .foregroundStyle(Palette.cocoaSoft)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The guest's code-drawn sprite (or final art) for SwiftUI.
struct GuestPortrait: View {
    let guest: GuestID
    var height: CGFloat = 100

    var body: some View {
        Image(uiImage: HouseArt.guestImage(guest))
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(height: height)
            .accessibilityLabel(Text(guest.name))
    }
}
