import SwiftUI

/// The "Venner" place on the town map: other players the player can visit.
struct FriendsListPopup: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        PopupCard(title: "Venner", onClose: { store.dismissPopup() }) {
            Text("Besøg dine venner én gang om dagen. Hjælp til og giv en gave.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)

            ScrollView {
                VStack(spacing: Spacing.s) {
                    ForEach(FriendID.allCases) { friend in
                        FriendRow(friend: friend)
                    }
                }
                .padding(.vertical, Spacing.xxs)
            }
            .frame(height: 340)
            .scrollIndicators(.hidden)
        }
    }
}

private struct FriendRow: View {
    let friend: FriendID
    @Environment(GameStore.self) private var store

    var body: some View {
        let state = store.state
        let today = store.today
        ShopRow {
            FriendPortrait(friend: friend, height: 52)
                .frame(width: 44, height: 56)
        } info: {
            Text(friend.name)
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
            Text(verbatim: friend.handle)
                .font(.mlCaption)
                .foregroundStyle(Palette.cocoaSoft)
                .lineLimit(1)
            if state.friendStatus(friend) == .available {
                FriendHearts(hearts: state.progress(with: friend).hearts, showsProgress: false, size: 14)
            } else {
                Text("Spiller på niveau \(friend.playerLevel)")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.lavenderDeep)
            }
        } action: {
            switch state.friendStatus(friend) {
            case .needsLevel(let level):
                LockedLabel(text: "Niveau \(level)")
            case .available:
                let hasNews = state.canDoChore(for: friend, today: today) || state.canGiveGift(to: friend, today: today)
                Button("Besøg") {
                    store.visitFriend(friend)
                }
                .buttonStyle(MiniButtonStyle(kind: hasNews ? .success : .secondary))
                .overlay(alignment: .topTrailing) {
                    if hasNews {
                        Circle()
                            .fill(Palette.coral)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                            .offset(x: 4, y: -4)
                    }
                }
            }
        }
    }
}

/// A friend reached a new friendship level; at the top level they give their unique decoration.
struct FriendLevelPopup: View {
    let friend: FriendID
    let level: Int
    @Environment(GameStore.self) private var store
    @State private var appeared = false

    var body: some View {
        let name = String(localized: friend.name)
        let isBest = level >= GameBalance.maxFriendLevel
        PopupCard(title: nil, onClose: nil) {
            ZStack {
                SunburstView()
                    .frame(width: 240, height: 240)
                FriendPortrait(friend: friend, height: 120)
            }
            .frame(height: 140)
            .scaleEffect(appeared ? 1 : 0.3)

            FriendHearts(hearts: GameBalance.friendLevelThresholds[min(max(level, 1), GameBalance.maxFriendLevel) - 1],
                         showsProgress: false)

            Text(FriendID.title(level: level))
                .font(.mlTitle)
                .foregroundStyle(Palette.cocoa)
            Text("\(name) har en gave til dig:")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoaSoft)
                .multilineTextAlignment(.center)

            RewardChips(reward: GameBalance.friendLevelGift(level: level))

            if isBest {
                let decor = friend.gift
                let room = String(localized: decor.room.definiteName)
                HStack(spacing: Spacing.m) {
                    Image(uiImage: HouseArt.decorImage(decor))
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: 64, height: 64)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(decor.displayName)
                            .font(.mlHeadline)
                            .foregroundStyle(Palette.cocoa)
                        Text("Sat op i \(room)")
                            .font(.mlCaption)
                            .foregroundStyle(Palette.cocoaSoft)
                    }
                    Spacer(minLength: 0)
                }
                .padding(Spacing.m)
                .background(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).strokeBorder(Palette.gold, lineWidth: 3))
                .accessibilityElement(children: .combine)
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

/// One heart per friendship level, with the level's name and how far it is to the next.
struct FriendHearts: View {
    let hearts: Int
    var showsProgress = true
    var size: CGFloat = 22

    var body: some View {
        let level = GameBalance.friendLevel(hearts: hearts)
        VStack(spacing: Spacing.xxs) {
            HStack(spacing: Spacing.xs) {
                ForEach(Array(1...GameBalance.maxFriendLevel), id: \.self) { index in
                    Image(systemName: index <= level ? "heart.fill" : "heart")
                        .font(.system(size: size, weight: .bold))
                        .foregroundStyle(index <= level ? Palette.coral : Palette.sand)
                }
            }
            if showsProgress {
                Text(FriendID.title(level: level))
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoa)
                if let left = GameBalance.heartsToNextFriendLevel(hearts: hearts) {
                    Text("\(left) hjerter til næste niveau")
                        .font(.mlCaption)
                        .foregroundStyle(Palette.cocoaSoft)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The friend's code-drawn figure (or final art) for SwiftUI.
struct FriendPortrait: View {
    let friend: FriendID
    var height: CGFloat = 100

    var body: some View {
        Image(uiImage: HouseArt.friendImage(friend))
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(height: height)
            .accessibilityLabel(Text(friend.name))
    }
}
