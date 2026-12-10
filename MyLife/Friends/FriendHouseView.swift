import SpriteKit
import SwiftUI

/// Visiting a friend: look around their finished room (tap things for ideas), tidy up once a day
/// and bring the gift they love.
struct FriendHouseView: View {
    let friend: FriendID
    @Environment(GameStore.self) private var store
    /// Mess picked up on this visit (indexes into `FriendRoom.mess`).
    @State private var tidied: Set<Int> = []
    @State private var roomFrame: CGRect = .zero
    @State private var giftFrame: CGRect = .zero

    var body: some View {
        let state = store.state
        let today = store.today
        let canTidy = state.canDoChore(for: friend, today: today)
        ZStack {
            LinearGradient(colors: [Palette.cream, Palette.mint.opacity(0.45)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: Spacing.m) {
                header

                FriendRoom(friend: friend, showsMess: canTidy, tidied: tidied) { index in
                    tidy(index)
                } onDecor: { decor in
                    inspire(decor)
                }
                .clipShape(RoundedRectangle(cornerRadius: Radius.l, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).strokeBorder(.white, lineWidth: 4))
                .shadow(color: Palette.cocoa.opacity(0.15), radius: 8, y: 4)
                .padding(.horizontal, Spacing.l)
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    roomFrame = frame
                }

                ScrollView {
                    VStack(spacing: Spacing.m) {
                        SpeechCard(text: friend.greeting)
                        choreCard(canTidy: canTidy)
                        giftCard(state: state, today: today)
                        FriendHearts(hearts: state.progress(with: friend).hearts)
                            .padding(.vertical, Spacing.xs)
                    }
                    .padding(.horizontal, Spacing.l)
                    .padding(.bottom, Spacing.l)
                }
                .scrollIndicators(.hidden)
            }
        }
        .onChange(of: friend) { _, _ in
            tidied = []
        }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(spacing: Spacing.m) {
            Button {
                store.leaveFriend()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Palette.cocoa)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.white))
            }
            .accessibilityLabel(Text("Tilbage"))

            VStack(alignment: .leading, spacing: 2) {
                Text("Hjemme hos \(String(localized: friend.name))")
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoa)
                Text("\(friend.handle) · niveau \(friend.playerLevel)")
            }
            .font(.mlCaption)
            .foregroundStyle(Palette.cocoaSoft)
            Spacer()
        }
        .padding(.horizontal, Spacing.l)
        .padding(.top, Spacing.s)
    }

    @ViewBuilder
    private func choreCard(canTidy: Bool) -> some View {
        let reward = GameBalance.choreReward(friendLevel: store.state.friendLevel(friend))
        TaskCard(icon: "sparkles", tint: Palette.skyDeep) {
            Text("Hjælp med at rydde op")
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
            if canTidy {
                Text("Saml rodet op (\(tidied.count)/\(GameBalance.choreItems))")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoaSoft)
                RewardChips(reward: reward)
            } else {
                Text("Alt er pænt. Kom igen i morgen!")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.mintDeep)
            }
        }
    }

    @ViewBuilder
    private func giftCard(state: GameState, today: Int) -> some View {
        let ingredient = friend.likes
        let have = state.count(of: ingredient)
        let price = GameBalance.price(of: ingredient)
        let ingredientName = String(localized: ingredient.displayName)
        TaskCard(icon: "gift.fill", tint: Palette.coral) {
            Text("\(String(localized: friend.name)) elsker \(ingredientName)")
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
            if state.canGiveGift(to: friend, today: today) {
                Text("\(ingredient.emoji) Du har \(have)")
                Button {
                    let origin = giftFrame == .zero ? nil : CGPoint(x: giftFrame.midX, y: giftFrame.midY)
                    store.giveFriendGift(friend, from: origin)
                } label: {
                    if have > 0 {
                        Label("Giv", systemImage: "gift.fill")
                    } else {
                        HStack(spacing: Spacing.xs) {
                            Text("Køb og giv")
                            PriceLabel(cost: price)
                        }
                    }
                }
                .buttonStyle(MiniButtonStyle(kind: .gold))
                .disabled(have == 0 && state.coins < price)
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    giftFrame = frame
                }
            } else {
                Text("Tak for gaven i dag!")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.mintDeep)
            }
        }
        .font(.mlCaption)
        .foregroundStyle(Palette.cocoaSoft)
    }

    // MARK: - Actions

    private func tidy(_ index: Int) {
        guard !tidied.contains(index) else { return }
        tidied.insert(index)
        store.tidyUp()
        if tidied.count >= GameBalance.choreItems {
            let origin = roomFrame == .zero ? nil : CGPoint(x: roomFrame.midX, y: roomFrame.midY)
            store.finishChore(for: friend, from: origin)
        }
    }

    private func inspire(_ decor: DecorID) {
        let name = String(localized: decor.displayName)
        if decor.giftFrom != nil {
            store.showToast(String(localized: "\(name): en gave til en bedste ven"), icon: "heart.fill")
        } else if store.state.ownedDecor.contains(decor) {
            store.showToast(String(localized: "Du har også \(name)!"), icon: "checkmark.circle.fill")
        } else {
            store.showToast(String(localized: "\(name) fås på markedet"), icon: "basket.fill")
        }
    }
}

/// The friend's renovated room, drawn in room points (440 × 340) and scaled to fit the width.
private struct FriendRoom: View {
    let friend: FriendID
    let showsMess: Bool
    let tidied: Set<Int>
    let onMess: (Int) -> Void
    let onDecor: (DecorID) -> Void

    /// Where the mess lies (y-down room points), one per chore item.
    static let mess: [(emoji: String, point: CGPoint)] = [
        ("🧦", CGPoint(x: 120, y: 300)),
        ("📚", CGPoint(x: 178, y: 322)),
        ("☕️", CGPoint(x: 232, y: 292)),
        ("🧸", CGPoint(x: 288, y: 320)),
        ("🍂", CGPoint(x: 340, y: 300)),
    ]

    var body: some View {
        let size = HouseLayout.roomSize
        Color.clear
            .aspectRatio(size.width / size.height, contentMode: .fit)
            .overlay {
                GeometryReader { proxy in
                    canvas
                        .frame(width: size.width, height: size.height)
                        .scaleEffect(proxy.size.width / size.width, anchor: .topLeading)
                }
            }
    }

    private var canvas: some View {
        let size = HouseLayout.roomSize
        let objects = HouseObjectID.objects(in: friend.room)
            .sorted { HouseLayout.placement(for: $0).z < HouseLayout.placement(for: $1).z }
        return ZStack(alignment: .topLeading) {
            Image(uiImage: UIImage(cgImage: HouseArt.roomInterior(friend.room, condition: .renovated, size: size).cgImage()))
                .resizable()
                .frame(width: size.width, height: size.height)

            ForEach(objects) { object in
                let placement = HouseLayout.placement(for: object)
                Image(uiImage: UIImage(cgImage: HouseArt.prop(object, condition: .renovated).cgImage()))
                    .resizable()
                    .frame(width: placement.size.width, height: placement.size.height)
                    .position(Self.center(of: placement))
            }

            ForEach(friend.homeDecor) { decor in
                let placement = HouseLayout.placement(for: decor)
                Image(uiImage: HouseArt.decorImage(decor))
                    .resizable()
                    .frame(width: placement.size.width, height: placement.size.height)
                    .position(Self.center(of: placement))
                    .onTapGesture { onDecor(decor) }
                    .accessibilityLabel(Text(decor.displayName))
                    .accessibilityAddTraits(.isButton)
            }

            let pet = friend.pet.size
            Image(uiImage: HouseArt.petImage(friend.pet))
                .resizable()
                .frame(width: pet.width, height: pet.height)
                .position(x: 60 + pet.width / 2 - 20, y: 334 - pet.height / 2)

            FriendPortrait(friend: friend, height: 124)
                .position(x: 384, y: 334 - 62)

            if showsMess {
                ForEach(Self.mess.indices, id: \.self) { index in
                    let item = Self.mess[index]
                    let isTidied = tidied.contains(index)
                    Text(verbatim: item.emoji)
                        .font(.system(size: 38))
                        .frame(width: 60, height: 60)
                        .contentShape(Rectangle())
                        .scaleEffect(isTidied ? 0.2 : 1)
                        .opacity(isTidied ? 0 : 1)
                        .animation(.cozyBounce, value: isTidied)
                        .position(item.point)
                        .onTapGesture { onMess(index) }
                        .allowsHitTesting(!isTidied)
                        .accessibilityLabel(Text("Ryd op"))
                        .accessibilityAddTraits(.isButton)
                }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    /// Room-local placement (center origin, y up) to a SwiftUI center point (top-left origin, y down).
    static func center(of placement: ObjectPlacement) -> CGPoint {
        let size = HouseLayout.roomSize
        let centerY = placement.position.y + placement.size.height * (0.5 - placement.anchorY)
        return CGPoint(x: size.width / 2 + placement.position.x, y: size.height / 2 - centerY)
    }
}

/// What the friend says, in a speech bubble.
private struct SpeechCard: View {
    let text: LocalizedStringResource

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: "quote.bubble.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Palette.peach)
            Text(text)
                .font(.mlBody)
                .foregroundStyle(Palette.cocoa)
            Spacer(minLength: 0)
        }
        .padding(Spacing.m)
        .background(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).fill(.white))
    }
}

/// A card for one of today's things to do.
private struct TaskCard<Content: View>: View {
    let icon: String
    let tint: Color
    @ViewBuilder var content: Content

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.m) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Circle().fill(tint))
            VStack(alignment: .leading, spacing: Spacing.xs) {
                content
            }
            Spacer(minLength: 0)
        }
        .padding(Spacing.m)
        .background(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).fill(.white))
    }
}
