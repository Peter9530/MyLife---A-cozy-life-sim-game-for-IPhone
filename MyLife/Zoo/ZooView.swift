import SwiftUI

/// The zoo (full screen over the town map): the cash box with the visitors' ticket money,
/// and the animals to buy and feed.
struct ZooView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ZStack {
            LinearGradient(colors: [Palette.sky.opacity(0.55), Palette.sand.opacity(0.85)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: Spacing.m) {
                header
                ScrollView {
                    // Redrawn every second so the cash box and the timers move.
                    TimelineView(.periodic(from: .now, by: 1)) { _ in
                        content(now: store.now())
                    }
                    .padding(.horizontal, Spacing.l)
                    .padding(.bottom, Spacing.xl)
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private var header: some View {
        HStack(spacing: Spacing.m) {
            Button {
                store.closeZoo()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Palette.cocoa)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.white))
            }
            .accessibilityLabel(Text("Tilbage"))

            VStack(alignment: .leading, spacing: 2) {
                Text("Zoo")
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoa)
                Text("\(store.state.zoo?.enclosures.count ?? 0) af \(ZooAnimalID.allCases.count) dyr")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoaSoft)
            }
            Spacer()
        }
        .padding(.horizontal, Spacing.l)
        .padding(.top, Spacing.s)
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        if store.state.zoo != nil {
            VStack(alignment: .leading, spacing: Spacing.m) {
                CashBoxCard(cash: store.state.zooCash(now: now), fill: store.state.zooCashFill(now: now))

                SectionTitle(text: "Dyr")
                VStack(spacing: Spacing.s) {
                    ForEach(ZooAnimalID.allCases) { animal in
                        ZooAnimalRow(animal: animal, stage: store.state.zooAnimalStage(animal, now: now))
                    }
                }

                Text("Glade dyr lokker alle deres gæster. Sultne dyr kun halvdelen.")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoaSoft)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
            }
        }
    }
}

// MARK: - Cash box

private struct CashBoxCard: View {
    let cash: Int
    /// 1 when the cash box is full (no more tickets until it's emptied).
    let fill: Double
    @Environment(GameStore.self) private var store
    @State private var frame: CGRect = .zero

    var body: some View {
        HStack(spacing: Spacing.m) {
            Text(verbatim: "🎟️")
                .font(.system(size: 38))
                .frame(width: 56, height: 56)
                .background(Circle().fill(Palette.cream))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("Billetkassen")
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoa)
                HStack(spacing: Spacing.xxs) {
                    CoinIcon(size: 18)
                    Text(cash, format: .number)
                        .font(.mlHeadline)
                        .monospacedDigit()
                        .foregroundStyle(Palette.cocoa)
                }
                CozyProgressBar(value: fill, colors: [Palette.butter, Palette.gold])
                    .frame(height: 8)
                Group {
                    if fill >= 1 {
                        Text("Kassen er fuld. Tøm den!")
                            .foregroundStyle(Palette.coralDeep)
                    } else {
                        Text("Fuld efter \(Int(GameBalance.zooCashCap / 3_600)) timer")
                            .foregroundStyle(Palette.cocoaSoft)
                    }
                }
                .font(.mlCaption)
            }

            Spacer(minLength: Spacing.xs)

            Button("Tøm") {
                let origin = frame == .zero ? nil : CGPoint(x: frame.midX, y: frame.midY)
                store.collectZooCash(from: origin)
            }
            .buttonStyle(MiniButtonStyle(kind: .gold))
            .disabled(cash < 1)
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .global)
            } action: { frame in
                self.frame = frame
            }
        }
        .padding(Spacing.m)
        .background(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).strokeBorder(Palette.gold, lineWidth: 3))
    }
}

// MARK: - Animals

private struct ZooAnimalRow: View {
    let animal: ZooAnimalID
    let stage: ZooAnimalStage
    @Environment(GameStore.self) private var store
    @State private var frame: CGRect = .zero
    /// Bumped when the animal is tapped, for a little hop.
    @State private var hops = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let economy = GameBalance.zooAnimal(animal)
        ShopRow {
            Button {
                if !reduceMotion { hops += 1 }
                store.greetZooAnimal()
            } label: {
                Text(verbatim: animal.emoji)
                    .font(.system(size: 34))
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(isOwned ? Palette.cream : Palette.creamDeep))
                    .opacity(isOwned ? 1 : 0.5)
                    .phaseAnimator([CGFloat(0), -10, 0], trigger: hops) { view, offset in
                        view.offset(y: offset)
                    } animation: { _ in
                        .spring(response: 0.2, dampingFraction: 0.5)
                    }
            }
            .buttonStyle(.plain)
            .disabled(!isOwned)
            .accessibilityHidden(true)
        } info: {
            Text(animal.displayName)
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
            HStack(spacing: Spacing.xxs) {
                CoinIcon(size: 14)
                Text("\(economy.coinsPerHour) i timen")
            }
            .font(.mlCaption)
            .foregroundStyle(Palette.cocoaSoft)
            switch stage {
            case .happy(let remaining, let progress):
                HStack(spacing: Spacing.xs) {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(Palette.coral)
                    CozyProgressBar(value: progress, colors: [Palette.rose, Palette.coral])
                        .frame(height: 8)
                    Text(verbatim: FarmClock.text(remaining))
                        .monospacedDigit()
                        .foregroundStyle(Palette.cocoaSoft)
                }
                .font(.mlCaption)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Glad i \(FarmClock.text(remaining))"))
            case .hungry:
                Text("Sulten")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.coralDeep)
            case .needsLevel, .forSale:
                EmptyView()
            }
        } action: {
            switch stage {
            case .needsLevel(let level):
                HStack(spacing: Spacing.xxs) {
                    Image(systemName: "lock.fill")
                    Text("Niveau \(level)")
                }
                .font(.mlCaption)
                .foregroundStyle(Palette.cocoaSoft)
            case .forSale(let price):
                Button {
                    store.buyZooAnimal(animal)
                } label: {
                    PriceLabel(cost: price)
                }
                .buttonStyle(MiniButtonStyle(kind: .gold))
                .disabled(store.state.coins < price)
            case .hungry:
                Button {
                    let origin = frame == .zero ? nil : CGPoint(x: frame.midX, y: frame.midY)
                    store.feedZooAnimal(animal, from: origin)
                } label: {
                    HStack(spacing: Spacing.xxs) {
                        Text("Fodr")
                        PriceLabel(cost: economy.feedCost, iconSize: 16)
                    }
                }
                .buttonStyle(MiniButtonStyle(kind: .success))
                .disabled(store.state.coins < economy.feedCost)
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    self.frame = frame
                }
            case .happy:
                Image(systemName: "face.smiling.inverse")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Palette.mintDeep)
                    .accessibilityLabel(Text("Glad"))
            }
        }
    }

    private var isOwned: Bool {
        switch stage {
        case .hungry, .happy: true
        case .needsLevel, .forSale: false
        }
    }
}
