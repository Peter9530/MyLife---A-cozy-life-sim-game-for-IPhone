import SwiftUI

/// The farm (full screen over the town map): fields to sow and harvest, animals to feed,
/// and the pantry, where extra produce can be sold.
struct FarmView: View {
    @Environment(GameStore.self) private var store
    /// The field whose seed picker is open.
    @State private var sowing: Int?

    var body: some View {
        ZStack {
            LinearGradient(colors: [Palette.sky.opacity(0.55), Color(hex: PaletteHex.grass).opacity(0.75)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: Spacing.m) {
                header
                ScrollView {
                    // Redrawn every second so the timers count down.
                    TimelineView(.periodic(from: .now, by: 1)) { _ in
                        content(now: store.now())
                    }
                    .padding(.horizontal, Spacing.l)
                    .padding(.bottom, Spacing.xl)
                }
                .scrollIndicators(.hidden)
            }

            if let field = sowing {
                SeedPicker(field: field) {
                    sowing = nil
                }
                .transition(.opacity)
            }
        }
        .animation(.cozyBounce, value: sowing)
    }

    private var header: some View {
        HStack(spacing: Spacing.m) {
            Button {
                store.closeFarm()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Palette.cocoa)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.white))
            }
            .accessibilityLabel(Text("Tilbage"))

            VStack(alignment: .leading, spacing: 2) {
                Text("Gården")
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoa)
                Text("\(store.state.farm?.harvests ?? 0) høstet i alt")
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
        if let farm = store.state.farm {
            VStack(alignment: .leading, spacing: Spacing.m) {
                SectionTitle(text: "Marker")
                LazyVGrid(columns: [GridItem(.flexible(), spacing: Spacing.m), GridItem(.flexible(), spacing: Spacing.m)],
                          spacing: Spacing.m) {
                    ForEach(farm.fields.indices, id: \.self) { index in
                        FieldTile(index: index, stage: store.state.plotStage(index, now: now)) {
                            sowing = index
                        }
                    }
                    if let price = store.state.nextFieldPrice {
                        BuyFieldTile(price: price)
                    }
                }

                SectionTitle(text: "Dyr")
                VStack(spacing: Spacing.s) {
                    ForEach(FarmAnimal.allCases) { animal in
                        AnimalRow(animal: animal, stage: store.state.penStage(animal, now: now))
                    }
                }

                SectionTitle(text: "Spisekammer")
                PantryList()
            }
        }
    }
}

/// "12 min", "1 t 5 min" …
enum FarmClock {
    static func text(_ remaining: TimeInterval) -> String {
        let seconds = max(0, Int(remaining.rounded(.up)))
        if seconds < 60 { return String(localized: "\(seconds) s") }
        let minutes = (seconds + 59) / 60
        if minutes < 60 { return String(localized: "\(minutes) min") }
        let hours = minutes / 60
        let rest = minutes % 60
        return rest == 0 ? String(localized: "\(hours) t") : String(localized: "\(hours) t \(rest) min")
    }
}

// MARK: - Fields

private struct FieldTile: View {
    let index: Int
    let stage: PlotStage
    let onSow: () -> Void
    @Environment(GameStore.self) private var store
    @State private var frame: CGRect = .zero

    var body: some View {
        Button {
            tap()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                    .fill(Color(hex: 0x9A7458))
                VStack(spacing: 14) {
                    ForEach(0..<4, id: \.self) { _ in
                        Capsule()
                            .fill(Color(hex: 0x7E5C44))
                            .frame(height: 6)
                    }
                }
                .padding(.horizontal, Spacing.m)
                label
            }
            .frame(height: 120)
            .overlay(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).strokeBorder(.white.opacity(0.7), lineWidth: 3))
        }
        .buttonStyle(BouncyPressStyle())
        .accessibilityLabel(accessibilityText)
        .onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .global)
        } action: { frame in
            self.frame = frame
        }
    }

    @ViewBuilder
    private var label: some View {
        switch stage {
        case .empty:
            VStack(spacing: Spacing.xxs) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 28, weight: .bold))
                Text("Så")
                    .font(.mlHeadline)
            }
            .foregroundStyle(.white)
        case .growing(let crop, let remaining, let progress):
            VStack(spacing: Spacing.xs) {
                Text(verbatim: crop.emoji)
                    .font(.system(size: 26 + 22 * CGFloat(progress)))
                    .opacity(0.55 + 0.45 * progress)
                Text(verbatim: FarmClock.text(remaining))
                    .font(.mlCaption)
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, Spacing.s)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(.black.opacity(0.25)))
            }
            .accessibilityElement(children: .combine)
        case .ready(let crop):
            VStack(spacing: Spacing.xs) {
                Text(verbatim: crop.emoji)
                    .font(.system(size: 50))
                Text("Høst")
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoa)
                    .padding(.horizontal, Spacing.m)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Palette.gold))
            }
        }
    }

    private var accessibilityText: Text {
        switch stage {
        case .empty:
            Text("Mark \(index + 1): tom")
        case .growing(let crop, let remaining, _):
            Text("Mark \(index + 1): \(String(localized: crop.displayName)), \(FarmClock.text(remaining)) tilbage")
        case .ready(let crop):
            Text("Mark \(index + 1): \(String(localized: crop.displayName)) er klar til høst")
        }
    }

    private func tap() {
        switch stage {
        case .empty:
            onSow()
        case .ready:
            let origin = frame == .zero ? nil : CGPoint(x: frame.midX, y: frame.midY)
            store.harvest(index, from: origin)
        case .growing:
            break
        }
    }
}

private struct BuyFieldTile: View {
    let price: Int
    @Environment(GameStore.self) private var store

    var body: some View {
        Button {
            store.buyField()
        } label: {
            VStack(spacing: Spacing.xs) {
                Image(systemName: "plus.square.dashed")
                    .font(.system(size: 28, weight: .bold))
                Text("Ny mark")
                    .font(.mlHeadline)
                PriceLabel(cost: price, iconSize: 18)
                    .font(.mlCaption)
            }
            .foregroundStyle(Palette.cocoa)
            .frame(maxWidth: .infinity)
            .frame(height: 120)
            .background(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).fill(.white.opacity(0.6)))
            .overlay(RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .strokeBorder(Palette.cocoaSoft.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
        }
        .buttonStyle(BouncyPressStyle())
        .disabled(store.state.coins < price)
    }
}

/// Choose what to sow in an empty field.
private struct SeedPicker: View {
    let field: Int
    let onClose: () -> Void
    @Environment(GameStore.self) private var store

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)

            PopupCard(title: "Hvad vil du så?", onClose: onClose) {
                VStack(spacing: Spacing.s) {
                    ForEach(CropID.allCases) { crop in
                        let economy = GameBalance.crop(crop)
                        let product = String(localized: crop.product.displayName)
                        ShopRow {
                            Text(verbatim: crop.emoji)
                                .font(.system(size: 34))
                                .accessibilityHidden(true)
                                .frame(width: 48, height: 48)
                        } info: {
                            Text(crop.displayName)
                                .font(.mlHeadline)
                                .foregroundStyle(Palette.cocoa)
                            Text("\(FarmClock.text(economy.growTime)) · \(economy.yield) \(product)")
                                .font(.mlCaption)
                                .foregroundStyle(Palette.cocoaSoft)
                        } action: {
                            Button {
                                store.plant(crop, in: field)
                                onClose()
                            } label: {
                                PriceLabel(cost: economy.seedCost)
                            }
                            .buttonStyle(MiniButtonStyle(kind: .success))
                            .disabled(store.state.coins < economy.seedCost)
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.l)
        }
    }
}

// MARK: - Animals

private struct AnimalRow: View {
    let animal: FarmAnimal
    let stage: PenStage
    @Environment(GameStore.self) private var store
    @State private var frame: CGRect = .zero

    var body: some View {
        let economy = GameBalance.animal(animal)
        let product = String(localized: animal.product.displayName)
        ShopRow {
            Text(verbatim: animal.emoji)
                .font(.system(size: 34))
                .accessibilityHidden(true)
                .frame(width: 48, height: 48)
                .background(Circle().fill(Palette.cream))
                .opacity(stage == .notOwned ? 0.5 : 1)
        } info: {
            Text(animal.displayName)
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
            Text("Giver \(economy.yield) \(product) på \(FarmClock.text(economy.time))")
                .font(.mlCaption)
                .foregroundStyle(Palette.cocoaSoft)
            if case .busy(let remaining, let progress) = stage {
                HStack(spacing: Spacing.xs) {
                    CozyProgressBar(value: progress)
                        .frame(height: 8)
                    Text(verbatim: FarmClock.text(remaining))
                        .font(.mlCaption)
                        .monospacedDigit()
                        .foregroundStyle(Palette.cocoaSoft)
                }
            }
        } action: {
            switch stage {
            case .notOwned:
                Button {
                    store.buyAnimal(animal)
                } label: {
                    PriceLabel(cost: economy.price)
                }
                .buttonStyle(MiniButtonStyle(kind: .gold))
                .disabled(store.state.coins < economy.price)
            case .hungry:
                Button {
                    store.feed(animal)
                } label: {
                    HStack(spacing: Spacing.xxs) {
                        Text("Fodr")
                        PriceLabel(cost: economy.feedCost, iconSize: 16)
                    }
                }
                .buttonStyle(MiniButtonStyle(kind: .success))
                .disabled(store.state.coins < economy.feedCost)
            case .busy:
                Image(systemName: "hourglass")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Palette.cocoaSoft)
                    .accessibilityLabel(Text("Venter"))
            case .ready:
                Button("Saml ind") {
                    let origin = frame == .zero ? nil : CGPoint(x: frame.midX, y: frame.midY)
                    store.collect(animal, from: origin)
                }
                .buttonStyle(MiniButtonStyle(kind: .gold))
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    self.frame = frame
                }
            }
        }
    }
}

// MARK: - Pantry

private struct PantryList: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let items = IngredientID.allCases.filter { store.state.count(of: $0) > 0 }
        if items.isEmpty {
            Text("Spisekammeret er tomt. Høst noget!")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoaSoft)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.m)
        } else {
            VStack(spacing: Spacing.s) {
                ForEach(items) { ingredient in
                    PantryRow(ingredient: ingredient)
                }
            }
        }
    }
}

private struct PantryRow: View {
    let ingredient: IngredientID
    @Environment(GameStore.self) private var store
    @State private var frame: CGRect = .zero

    var body: some View {
        let amount = store.state.count(of: ingredient)
        ShopRow {
            Text(verbatim: ingredient.emoji)
                .font(.system(size: 30))
                .accessibilityHidden(true)
                .frame(width: 48, height: 40)
        } info: {
            Text(ingredient.displayName)
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
            Text("×\(amount)")
                .font(.mlCaption)
                .foregroundStyle(Palette.cocoaSoft)
        } action: {
            Button {
                let origin = frame == .zero ? nil : CGPoint(x: frame.midX, y: frame.midY)
                store.sellAll(ingredient, from: origin)
            } label: {
                HStack(spacing: Spacing.xxs) {
                    Text("Sælg")
                    PriceLabel(cost: amount * GameBalance.sellPrice(of: ingredient), iconSize: 16)
                }
            }
            .buttonStyle(MiniButtonStyle(kind: .secondary))
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .global)
            } action: { frame in
                self.frame = frame
            }
        }
    }
}

/// A section heading on the farm and zoo screens.
struct SectionTitle: View {
    let text: LocalizedStringKey

    var body: some View {
        Text(text)
            .font(.mlTitle)
            .foregroundStyle(Palette.cocoa)
            .padding(.top, Spacing.xs)
    }
}
