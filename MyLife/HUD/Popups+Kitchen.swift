import SwiftUI

// MARK: - Recipes

/// The recipe list, opened by tapping the repaired stove.
struct KitchenPopup: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        PopupCard(title: "Opskrifter", onClose: { store.dismissPopup() }) {
            Text("Lav en ret og sælg den for mønter.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)

            ScrollView {
                VStack(spacing: Spacing.s) {
                    ForEach(RecipeID.allCases) { recipe in
                        RecipeRow(recipe: recipe)
                    }
                }
                .padding(.vertical, Spacing.xxs)
            }
            .frame(height: 380)
            .scrollIndicators(.hidden)
        }
    }
}

private struct RecipeRow: View {
    let recipe: RecipeID
    @Environment(GameStore.self) private var store

    var body: some View {
        let state = store.state
        let status = state.cookStatus(for: recipe)
        let needs = GameBalance.recipe(recipe).ingredients
        let reward = GameBalance.dishReward(recipe, stars: 2)
        ShopRow {
            EmojiBadge(emoji: recipe.emoji)
        } info: {
            Text(recipe.displayName)
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
            if needs.isEmpty {
                Text("Ingen ingredienser")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoaSoft)
            } else {
                HStack(spacing: Spacing.xs) {
                    ForEach(IngredientID.allCases.filter { needs[$0] != nil }) { ingredient in
                        let need = needs[ingredient] ?? 0
                        let have = state.count(of: ingredient)
                        Text(verbatim: "\(ingredient.emoji)\(min(have, need))/\(need)")
                            .font(.mlCaption)
                            .foregroundStyle(have >= need ? Palette.mintDeep : Palette.coralDeep)
                    }
                }
            }
            HStack(spacing: Spacing.xxs) {
                CoinIcon(size: 16)
                Text(reward.coins, format: .number)
                XPIcon(size: 16)
                Text(reward.xp, format: .number)
            }
            .font(.mlCaption)
            .foregroundStyle(Palette.cocoaSoft)
        } action: {
            switch status {
            case .ready:
                Button("Lav") {
                    store.startCooking(recipe)
                }
                .buttonStyle(MiniButtonStyle(kind: .success))
            case .missing:
                let price = state.priceOfMissing(for: recipe)
                Button {
                    store.buyMissingAndCook(recipe)
                } label: {
                    VStack(spacing: 0) {
                        Text("Køb og lav")
                            .font(.mlCaption)
                        PriceLabel(cost: price, iconSize: 16)
                    }
                }
                .buttonStyle(MiniButtonStyle(kind: .gold))
                .disabled(state.coins < price)
            case .locked(let level):
                LockedLabel(text: "Niveau \(level)")
            case .needsStove:
                EmptyView()
            }
        }
        .opacity(isLocked(status) ? 0.65 : 1)
    }

    private func isLocked(_ status: CookStatus) -> Bool {
        if case .locked = status { return true }
        return false
    }
}

// MARK: - Cooking mini-game

/// Runs a recipe's steps: tap to chop, stop the marker in the middle to stir and bake.
struct CookingPopup: View {
    let recipe: RecipeID
    @Environment(GameStore.self) private var store
    @State private var stepIndex = 0
    @State private var grades: [StepGrade] = []
    @State private var chops = 0
    @State private var stepStart = Date.now
    /// Where the marker stopped (frozen while the result shows).
    @State private var stoppedAt: Double?
    @State private var result: StepGrade?
    /// Bumped after each step; drives the short pause before the next one.
    @State private var advanceToken = 0

    private var steps: [CookingStep] { recipe.steps }

    var body: some View {
        let name = String(localized: recipe.displayName)
        PopupCard(title: "\(name)", onClose: { store.cancelCooking() }) {
            Text(verbatim: recipe.emoji)
                .font(.system(size: 64))
                .scaleEffect(result == .perfect ? 1.2 : 1)
                .animation(.cozyBounce, value: result)
                .accessibilityHidden(true)

            StepDots(total: steps.count, grades: grades, current: stepIndex)

            if stepIndex < steps.count {
                let step = steps[stepIndex]
                VStack(spacing: Spacing.m) {
                    Text(title(for: step))
                        .font(.mlTitle)
                        .foregroundStyle(Palette.cocoa)
                    Group {
                        if let result {
                            Text(gradeText(result))
                                .font(.mlHeadline)
                                .foregroundStyle(gradeColor(result))
                        } else {
                            Text(hint(for: step))
                                .font(.mlBody)
                                .foregroundStyle(Palette.cocoaSoft)
                        }
                    }
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 44)

                    switch step {
                    case .chop(let taps):
                        chopView(taps: taps)
                    case .stir, .bake:
                        timingView(step)
                    }
                }
                .id(stepIndex)
            }
        }
        .onAppear { stepStart = .now }
        .task(id: advanceToken) {
            guard advanceToken > 0 else { return }
            do {
                try await Task.sleep(for: .milliseconds(750))
            } catch {
                return
            }
            advance()
        }
    }

    private func chopView(taps: Int) -> some View {
        VStack(spacing: Spacing.l) {
            CozyProgressBar(value: Double(chops) / Double(max(taps, 1)))
            Button {
                chop(taps: taps)
            } label: {
                HStack(spacing: Spacing.s) {
                    Text(verbatim: "🔪")
                    Text("Hak!")
                }
            }
            .buttonStyle(.cozy(.primary, fullWidth: true))
        }
    }

    private func timingView(_ step: CookingStep) -> some View {
        let period = CookingTiming.period(for: step)
        return VStack(spacing: Spacing.l) {
            TimelineView(.animation(minimumInterval: nil, paused: stoppedAt != nil)) { context in
                let position = stoppedAt
                    ?? CookingTiming.position(elapsed: context.date.timeIntervalSince(stepStart), period: period)
                TimingBar(position: position, marker: step == .bake ? "🔥" : "🥄")
            }
            Button("Stop!") {
                stop(step)
            }
            .buttonStyle(.cozy(.primary, fullWidth: true))
        }
    }

    private func chop(taps: Int) {
        guard result == nil else { return }
        chops += 1
        store.cookingChop()
        if chops >= taps {
            finishStep(.perfect)
        }
    }

    private func stop(_ step: CookingStep) {
        guard result == nil else { return }
        let position = CookingTiming.position(elapsed: Date.now.timeIntervalSince(stepStart),
                                              period: CookingTiming.period(for: step))
        stoppedAt = position
        finishStep(CookingTiming.grade(position: position))
    }

    private func finishStep(_ grade: StepGrade) {
        result = grade
        grades.append(grade)
        store.cookingStepDone(grade)
        advanceToken += 1
    }

    private func advance() {
        guard stepIndex + 1 < steps.count else {
            store.finishCooking(recipe, grades: grades)
            return
        }
        stepIndex += 1
        chops = 0
        stoppedAt = nil
        result = nil
        stepStart = .now
    }

    private func title(for step: CookingStep) -> LocalizedStringKey {
        switch step {
        case .chop: "Hak ingredienserne"
        case .stir: "Rør i gryden"
        case .bake: "Bag i ovnen"
        }
    }

    private func hint(for step: CookingStep) -> LocalizedStringKey {
        switch step {
        case .chop: "Tryk hurtigt på knappen."
        case .stir, .bake: "Tryk stop, når den er midt i det grønne felt."
        }
    }

    private func gradeText(_ grade: StepGrade) -> LocalizedStringKey {
        switch grade {
        case .perfect: "Perfekt!"
        case .good: "Godt!"
        case .miss: "Lidt skævt, men det går nok."
        }
    }

    private func gradeColor(_ grade: StepGrade) -> Color {
        switch grade {
        case .perfect: Palette.mintDeep
        case .good: Palette.goldDeep
        case .miss: Palette.coralDeep
        }
    }
}

/// The bar with the green "perfect" middle and the moving spoon/flame.
private struct TimingBar: View {
    let position: Double
    let marker: String

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let good = width * GameBalance.goodZone * 2
            let perfect = width * GameBalance.perfectZone * 2
            ZStack {
                Capsule()
                    .fill(Palette.creamDeep)
                    .frame(height: 24)
                Capsule()
                    .fill(Palette.butter)
                    .frame(width: good, height: 24)
                Capsule()
                    .fill(Palette.mint)
                    .frame(width: perfect, height: 24)
                Text(verbatim: marker)
                    .font(.system(size: 34))
                    .position(x: width * position, y: geo.size.height / 2)
            }
            .frame(width: width, height: geo.size.height)
        }
        .frame(height: 48)
        .padding(.horizontal, Spacing.s)
        .accessibilityHidden(true)
    }
}

private struct StepDots: View {
    let total: Int
    let grades: [StepGrade]
    let current: Int

    var body: some View {
        HStack(spacing: Spacing.s) {
            ForEach(0..<total, id: \.self) { index in
                Circle()
                    .fill(color(for: index))
                    .frame(width: 16, height: 16)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
            }
        }
        .accessibilityHidden(true)
    }

    private func color(for index: Int) -> Color {
        if index < grades.count {
            switch grades[index] {
            case .perfect: return Palette.mintDeep
            case .good: return Palette.gold
            case .miss: return Palette.coral
            }
        }
        return index == current ? Palette.peach : Palette.sand
    }
}

// MARK: - Finished dish

/// The dish is done: show the stars and sell it.
struct DishReadyPopup: View {
    let recipe: RecipeID
    let stars: Int
    @Environment(GameStore.self) private var store
    @State private var appeared = false
    @State private var buttonFrame: CGRect = .zero

    var body: some View {
        let name = String(localized: recipe.displayName)
        PopupCard(title: nil, onClose: nil) {
            ZStack {
                SunburstView()
                    .frame(width: 240, height: 240)
                Text(verbatim: recipe.emoji)
                    .font(.system(size: 96))
            }
            .frame(height: 140)
            .scaleEffect(appeared ? 1 : 0.3)
            .accessibilityHidden(true)

            Text("\(name) er klar!")
                .font(.mlTitle)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)

            HStack(spacing: Spacing.s) {
                ForEach(Array(1...3), id: \.self) { index in
                    Image(systemName: "star.fill")
                        .font(.system(size: 36, weight: .black))
                        .foregroundStyle(index <= stars ? Palette.gold : Palette.creamDeep)
                        .shadow(color: index <= stars ? Palette.goldDeep : .clear, radius: 0, x: 0, y: 3)
                        .scaleEffect(appeared ? 1 : 0.2)
                        .animation(.spring(response: 0.45, dampingFraction: 0.5).delay(0.15 * Double(index)), value: appeared)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(stars) stjerner"))

            Text(verdict)
                .font(.mlBody)
                .foregroundStyle(Palette.cocoaSoft)

            if let visit = store.state.guestWishing(recipe) {
                let guestName = String(localized: visit.guest.name)
                HStack(spacing: Spacing.s) {
                    GuestPortrait(guest: visit.guest, height: 48)
                    Text("\(guestName) ønsker sig denne ret!")
                        .font(.mlHeadline)
                        .foregroundStyle(Palette.cocoa)
                }
                RewardChips(reward: GameBalance.guestReward(recipe, stars: stars))

                Button {
                    store.serveGuest(visit.guest, stars: stars, from: origin)
                } label: {
                    Label("Servér for \(guestName)", systemImage: "heart.fill")
                }
                .buttonStyle(.cozy(.gold, fullWidth: true))
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    buttonFrame = frame
                }

                Button("Sælg i stedet") {
                    store.sellDish(recipe, stars: stars, from: origin)
                }
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoaSoft)
            } else {
                RewardChips(reward: GameBalance.dishReward(recipe, stars: stars))

                Button {
                    store.sellDish(recipe, stars: stars, from: origin)
                } label: {
                    Label("Sælg", systemImage: "basket.fill")
                }
                .buttonStyle(.cozy(.gold, fullWidth: true))
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    buttonFrame = frame
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.55).delay(0.05)) {
                appeared = true
            }
        }
    }

    /// Where the coins fly from: the main button.
    private var origin: CGPoint? {
        buttonFrame == .zero ? nil : CGPoint(x: buttonFrame.midX, y: buttonFrame.midY)
    }

    private var verdict: LocalizedStringKey {
        switch stars {
        case 3: "Perfekt lavet!"
        case 2: "Rigtig godt!"
        default: "Det smager fint."
        }
    }
}

// MARK: - Shop

/// The shop: ingredients for cooking and decorations for the house.
struct ShopPopup: View {
    enum Tab { case ingredients, decor }

    @Environment(GameStore.self) private var store
    @State private var tab: Tab = .ingredients

    var body: some View {
        PopupCard(title: "Butik", onClose: { store.dismissPopup() }) {
            HStack(spacing: Spacing.s) {
                tabButton("Ingredienser", .ingredients)
                tabButton("Pynt", .decor)
            }

            ScrollView {
                VStack(spacing: Spacing.s) {
                    switch tab {
                    case .ingredients:
                        ForEach(IngredientID.allCases) { ingredient in
                            IngredientRow(ingredient: ingredient)
                        }
                    case .decor:
                        ForEach(DecorID.shopItems) { decor in
                            DecorRow(decor: decor)
                        }
                    }
                }
                .padding(.vertical, Spacing.xxs)
            }
            .frame(height: 380)
            .scrollIndicators(.hidden)
        }
    }

    private func tabButton(_ title: LocalizedStringKey, _ value: Tab) -> some View {
        let selected = tab == value
        return Button {
            tab = value
        } label: {
            Text(title)
                .font(.mlHeadline)
                .foregroundStyle(selected ? Color.white : Palette.cocoa)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.s)
                .background(Capsule().fill(selected ? Palette.coral : Color.white))
                .overlay(Capsule().strokeBorder(selected ? Palette.coralDeep : Palette.creamDeep, lineWidth: 2))
        }
        .buttonStyle(BouncyPressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct IngredientRow: View {
    let ingredient: IngredientID
    @Environment(GameStore.self) private var store

    var body: some View {
        let price = GameBalance.price(of: ingredient)
        let owned = store.state.count(of: ingredient)
        ShopRow {
            EmojiBadge(emoji: ingredient.emoji)
        } info: {
            Text(ingredient.displayName)
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
            Text("Du har \(owned)")
                .font(.mlCaption)
                .foregroundStyle(Palette.cocoaSoft)
        } action: {
            Button {
                store.buyIngredient(ingredient)
            } label: {
                PriceLabel(cost: price)
            }
            .buttonStyle(MiniButtonStyle(kind: .success))
            .disabled(store.state.coins < price)
        }
    }
}

private struct DecorRow: View {
    let decor: DecorID
    @Environment(GameStore.self) private var store
    @State private var buttonFrame: CGRect = .zero

    var body: some View {
        let status = store.state.decorStatus(decor)
        ShopRow {
            Image(uiImage: HouseArt.decorImage(decor))
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 40, height: 40)
                .frame(width: 52, height: 52)
                .background(Circle().fill(Palette.cream))
                .overlay(Circle().strokeBorder(Palette.creamDeep, lineWidth: 2))
                .accessibilityHidden(true)
        } info: {
            Text(decor.displayName)
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
            HStack(spacing: Spacing.xxs) {
                Image(systemName: decor.room.icon)
                Text(decor.room.displayName)
            }
            .font(.mlCaption)
            .foregroundStyle(Palette.cocoaSoft)
            Text("+\(GameBalance.decorXP(decor)) XP")
                .font(.mlCaption)
                .foregroundStyle(Palette.lavenderDeep)
        } action: {
            switch status {
            case .owned:
                Label("Sat op", systemImage: "checkmark.circle.fill")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.mintDeep)
            case .needsRoom:
                LockedLabel(text: "Rummet er lukket")
            case .giftOnly:
                LockedLabel(text: "Kun som gave")
            case .needsLevel(let level):
                LockedLabel(text: "Niveau \(level)")
            case .available(let cost):
                Button {
                    let origin = buttonFrame == .zero ? nil : CGPoint(x: buttonFrame.midX, y: buttonFrame.midY)
                    store.buyDecor(decor, from: origin)
                } label: {
                    PriceLabel(cost: cost)
                }
                .buttonStyle(MiniButtonStyle(kind: .gold))
                .disabled(store.state.coins < cost)
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    buttonFrame = frame
                }
            }
        }
    }
}

// MARK: - Pieces

/// White list row: icon, a column of text, and an action on the right.
struct ShopRow<Icon: View, Info: View, Action: View>: View {
    @ViewBuilder var icon: Icon
    @ViewBuilder var info: Info
    @ViewBuilder var action: Action

    var body: some View {
        HStack(spacing: Spacing.m) {
            icon
            VStack(alignment: .leading, spacing: 2) {
                info
            }
            Spacer(minLength: Spacing.xs)
            action
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.s)
        .background(RoundedRectangle(cornerRadius: Radius.m, style: .continuous).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: Radius.m, style: .continuous).strokeBorder(Palette.creamDeep, lineWidth: 2))
    }
}

/// Placeholder icon: an emoji on a round cream badge.
private struct EmojiBadge: View {
    let emoji: String
    var size: CGFloat = 52

    var body: some View {
        Text(verbatim: emoji)
            .font(.system(size: size * 0.55))
            .frame(width: size, height: size)
            .background(Circle().fill(Palette.cream))
            .overlay(Circle().strokeBorder(Palette.creamDeep, lineWidth: 2))
            .accessibilityHidden(true)
    }
}

struct PriceLabel: View {
    let cost: Int
    var iconSize: CGFloat = 20

    var body: some View {
        HStack(spacing: Spacing.xxs) {
            CoinIcon(size: iconSize)
            Text(cost, format: .number)
                .monospacedDigit()
        }
    }
}

struct LockedLabel: View {
    let text: LocalizedStringKey

    var body: some View {
        Label(text, systemImage: "lock.fill")
            .font(.mlCaption)
            .foregroundStyle(Palette.cocoaSoft)
            .lineLimit(1)
    }
}

/// A smaller version of the cozy button for list rows.
struct MiniButtonStyle: ButtonStyle {
    var kind: CozyButtonStyle.Kind = .success

    func makeBody(configuration: Configuration) -> some View {
        MiniButtonBody(configuration: configuration, kind: kind)
    }
}

struct MiniButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let kind: CozyButtonStyle.Kind
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(.mlHeadline)
            .foregroundStyle(kind.text)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.xs)
            .frame(minWidth: 76, minHeight: 42)
            .background {
                Capsule()
                    .fill(LinearGradient(colors: [kind.top, kind.bottom], startPoint: .top, endPoint: .bottom))
                    .shadow(color: kind.lip, radius: 0, x: 0, y: pressed ? 1 : 3)
            }
            .offset(y: pressed ? 2 : 0)
            .opacity(isEnabled ? 1 : 0.45)
            .animation(.spring(response: 0.22, dampingFraction: 0.55), value: pressed)
            .onChange(of: pressed) { _, isPressed in
                if isPressed { UIFeedback.press() }
            }
    }
}
