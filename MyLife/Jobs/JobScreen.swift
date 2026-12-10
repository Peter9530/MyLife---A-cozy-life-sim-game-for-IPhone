import SwiftUI

/// A shift at work: three customers in a row, each showing the design they want.
/// The player copies it with the tools at the bottom and taps "Færdig".
struct JobScreen: View {
    let shift: JobShift
    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var nails = NailDesign()
    @State private var look = MakeupLook()
    @State private var tool: BeautyTool = .color(.coral)
    /// Stars for the customer just finished (shows the result card).
    @State private var result: Int?

    var body: some View {
        ZStack {
            LinearGradient(colors: [Palette.cream, Palette.rose.opacity(0.5)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: Spacing.m) {
                header
                if let customer = shift.current {
                    CustomerWish(customer: customer)
                    workArea(for: customer)
                    toolbox
                    Button("Færdig") {
                        finish(customer)
                    }
                    .buttonStyle(.cozy(.success, fullWidth: true))
                    .padding(.horizontal, Spacing.xl)
                } else {
                    Spacer()
                }
            }
            .padding(.bottom, Spacing.s)

            if let result {
                ResultCard(job: shift.job, stars: result, isLast: shift.isFinished) {
                    nails = NailDesign()
                    look = MakeupLook()
                    self.result = nil
                }
                .transition(.pop(reduceMotion: reduceMotion))
            } else if shift.isFinished {
                ShiftSummary(shift: shift)
                    .transition(.pop(reduceMotion: reduceMotion))
            }
        }
        .animation(.cozyBounce, value: result)
        .onAppear {
            if let first = store.state.colors(in: shift.job).first {
                tool = .color(first)
            }
        }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: shift.job.icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Palette.coral))
            VStack(alignment: .leading, spacing: 2) {
                Text(shift.job.displayName)
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoa)
                Text("Kunde \(min(shift.currentIndex + 1, shift.customers.count)) af \(shift.customers.count)")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoaSoft)
            }
            Spacer()
            HStack(spacing: Spacing.xs) {
                ForEach(shift.customers.indices, id: \.self) { index in
                    Circle()
                        .fill(index < shift.stars.count ? Palette.mintDeep : (index == shift.currentIndex ? Palette.peach : Palette.sand))
                        .frame(width: 14, height: 14)
                }
            }
            CloseButton {
                store.quitShift()
            }
            .accessibilityLabel(Text("Stop vagten"))
        }
        .padding(.horizontal, Spacing.l)
        .padding(.top, Spacing.s)
    }

    @ViewBuilder
    private func workArea(for customer: JobCustomer) -> some View {
        GeometryReader { geo in
            let size = min(geo.size.width - Spacing.xl * 2, geo.size.height)
            Group {
                switch shift.job {
                case .nails:
                    HandView(design: nails, size: size, skin: skin(of: customer)) { index in
                        nails = nails.applying(tool, toNail: index)
                        store.beautyBrush()
                    }
                case .makeup:
                    let colors = HouseArt.guestColors(customer.guest)
                    FaceView(look: look, size: size, skin: Color(uiColor: colors.skin), hair: Color(uiColor: colors.hair)) { zone in
                        look = look.applying(tool, to: zone)
                        store.beautyBrush()
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .frame(minHeight: 180)
    }

    private var toolbox: some View {
        let colors = store.state.colors(in: shift.job)
        let arts = store.state.arts(in: shift.job)
        return VStack(spacing: Spacing.s) {
            ScrollView(.horizontal) {
                HStack(spacing: Spacing.s) {
                    ForEach(colors) { color in
                        ToolButton(selected: tool == .color(color), label: Text(color.displayName)) {
                            Circle()
                                .fill(color.color)
                                .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                                .frame(width: 34, height: 34)
                        } action: {
                            tool = .color(color)
                        }
                    }
                }
                .padding(.horizontal, Spacing.l)
                .padding(.vertical, Spacing.xxs)
            }
            .scrollIndicators(.hidden)

            ScrollView(.horizontal) {
                HStack(spacing: Spacing.s) {
                    if shift.job == .makeup {
                        ToolButton(selected: tool == .blush, label: Text("Rouge")) {
                            Circle()
                                .fill(Palette.rose)
                                .frame(width: 30, height: 30)
                                .overlay(Image(systemName: "sparkles").font(.system(size: 13, weight: .bold)).foregroundStyle(.white))
                        } action: {
                            tool = .blush
                        }
                    }
                    ForEach(arts) { art in
                        ToolButton(selected: tool == .art(art), label: Text(art.displayName)) {
                            NailView(color: .lavender, art: art)
                                .frame(width: 24, height: 34)
                        } action: {
                            tool = .art(art)
                        }
                    }
                    ToolButton(selected: tool == .eraser, label: Text("Viskelæder")) {
                        Image(systemName: "eraser.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(Palette.cocoaSoft)
                            .frame(width: 34, height: 34)
                    } action: {
                        tool = .eraser
                    }
                }
                .padding(.horizontal, Spacing.l)
                .padding(.vertical, Spacing.xxs)
            }
            .scrollIndicators(.hidden)
        }
    }

    private func skin(of customer: JobCustomer) -> Color {
        Color(uiColor: HouseArt.guestColors(customer.guest).skin)
    }

    private func finish(_ customer: JobCustomer) {
        let score: (points: Int, max: Int)
        switch customer.order {
        case .nails(let wish): score = JobScoring.points(nails, wish: wish)
        case .makeup(let wish): score = JobScoring.points(look, wish: wish)
        }
        let stars = JobScoring.stars(points: score.points, max: score.max)
        store.finishCustomer(stars: stars)
        result = stars
    }
}

// MARK: - Customer

/// The customer and a small picture of the design they want.
private struct CustomerWish: View {
    let customer: JobCustomer

    var body: some View {
        let name = String(localized: customer.guest.name)
        let colors = HouseArt.guestColors(customer.guest)
        HStack(spacing: Spacing.m) {
            GuestPortrait(guest: customer.guest, height: 96)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("\(name) vil gerne have:")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoaSoft)
                Group {
                    switch customer.order {
                    case .nails(let wish):
                        HandView(design: wish, size: 104, skin: Color(uiColor: colors.skin))
                    case .makeup(let wish):
                        FaceView(look: wish, size: 104, skin: Color(uiColor: colors.skin), hair: Color(uiColor: colors.hair))
                    }
                }
                .padding(Spacing.xs)
                .background(RoundedRectangle(cornerRadius: Radius.m, style: .continuous).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: Radius.m, style: .continuous).strokeBorder(Palette.peach, lineWidth: 3))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Spacing.l)
    }
}

/// A round tool in the toolbox.
private struct ToolButton<Icon: View>: View {
    let selected: Bool
    let label: Text
    @ViewBuilder var icon: Icon
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            icon
                .frame(width: 50, height: 50)
                .background(Circle().fill(.white))
                .overlay(Circle().strokeBorder(selected ? Palette.coral : Palette.creamDeep, lineWidth: selected ? 4 : 2))
                .scaleEffect(selected ? 1.08 : 1)
                .animation(.cozyBounce, value: selected)
        }
        .buttonStyle(BouncyPressStyle())
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - Results

/// Stars and pay for the customer just finished.
private struct ResultCard: View {
    let job: JobID
    let stars: Int
    let isLast: Bool
    let onContinue: () -> Void
    @Environment(GameStore.self) private var store
    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
            PopupCard(title: nil, onClose: nil) {
                HStack(spacing: Spacing.s) {
                    ForEach(Array(1...3), id: \.self) { index in
                        Image(systemName: "star.fill")
                            .font(.system(size: 44, weight: .black))
                            .foregroundStyle(index <= stars ? Palette.gold : Palette.creamDeep)
                            .shadow(color: index <= stars ? Palette.goldDeep : .clear, radius: 0, x: 0, y: 3)
                            .scaleEffect(appeared ? 1 : 0.2)
                            .animation(.spring(response: 0.45, dampingFraction: 0.5).delay(0.15 * Double(index)), value: appeared)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(stars) stjerner"))

                Text(verdict)
                    .font(.mlTitle)
                    .foregroundStyle(Palette.cocoa)
                RewardChips(reward: GameBalance.customerPay(job, jobLevel: store.state.jobLevel(job), stars: stars))

                Button(isLast ? LocalizedStringKey("Se lønnen") : LocalizedStringKey("Næste kunde")) {
                    onContinue()
                }
                .buttonStyle(.cozy(.gold, fullWidth: true))
            }
        }
        .onAppear { appeared = true }
    }

    private var verdict: LocalizedStringKey {
        switch stars {
        case 3: "Præcis som ønsket!"
        case 2: "Kunden er glad!"
        default: "Næsten. Kunden smiler alligevel."
        }
    }
}

/// End of the shift: what each customer paid, the bonus, and the button that collects it all.
private struct ShiftSummary: View {
    let shift: JobShift
    @Environment(GameStore.self) private var store
    @State private var buttonFrame: CGRect = .zero

    var body: some View {
        let jobLevel = store.state.jobLevel(shift.job)
        let bonus = GameBalance.shiftBonus(shift.job, jobLevel: jobLevel)
        let total = zip(shift.customers, shift.stars).reduce(bonus) {
            $0 + GameBalance.customerPay(shift.job, jobLevel: jobLevel, stars: $1.1)
        }
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
            PopupCard(title: "Vagten er slut", onClose: nil) {
                VStack(spacing: Spacing.s) {
                    ForEach(Array(zip(shift.customers, shift.stars).enumerated()), id: \.offset) { _, pair in
                        HStack(spacing: Spacing.s) {
                            GuestPortrait(guest: pair.0.guest, height: 36)
                            Text(pair.0.guest.name)
                                .font(.mlHeadline)
                                .foregroundStyle(Palette.cocoa)
                            Spacer()
                            HStack(spacing: 2) {
                                ForEach(Array(1...3), id: \.self) { index in
                                    Image(systemName: "star.fill")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(index <= pair.1 ? Palette.gold : Palette.creamDeep)
                                }
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text("\(pair.1) stjerner"))
                        }
                    }
                    HStack {
                        Image(systemName: "gift.fill")
                            .foregroundStyle(Palette.coral)
                        Text("Vagtbonus")
                            .font(.mlHeadline)
                            .foregroundStyle(Palette.cocoa)
                        Spacer()
                    }
                }
                .padding(Spacing.m)
                .background(RoundedRectangle(cornerRadius: Radius.m, style: .continuous).fill(.white))

                Text("Din løn:")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoaSoft)
                RewardChips(reward: total)

                Button {
                    let origin = buttonFrame == .zero ? nil : CGPoint(x: buttonFrame.midX, y: buttonFrame.midY)
                    store.collectShiftPay(from: origin)
                } label: {
                    Label("Hent løn", systemImage: "banknote.fill")
                }
                .buttonStyle(.cozy(.gold, fullWidth: true))
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    buttonFrame = frame
                }
            }
        }
    }
}
