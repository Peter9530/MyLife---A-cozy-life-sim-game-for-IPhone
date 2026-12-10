import SwiftUI

/// Inside a job's building on the town map: its level, typical pay and a button to start a shift.
struct JobPlacePopup: View {
    let job: JobID
    @Environment(GameStore.self) private var store

    var body: some View {
        let name = String(localized: job.displayName)
        PopupCard(title: "\(name)", onClose: { store.dismissPopup() }) {
            Text("En vagt er tre kunder. Lav det, de ønsker sig, og tjen mønter og XP.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)

            JobRow(job: job)
        }
    }
}

private struct JobRow: View {
    let job: JobID
    @Environment(GameStore.self) private var store

    var body: some View {
        let state = store.state
        let status = state.jobStatus(job)
        let open = status == .available
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(spacing: Spacing.m) {
                JobIcon(job: job, size: 48, muted: !open)
                VStack(alignment: .leading, spacing: 2) {
                    Text(job.displayName)
                        .font(.mlHeadline)
                        .foregroundStyle(Palette.cocoa)
                    if open {
                        Text("Niveau \(state.jobLevel(job))")
                            .font(.mlCaption)
                            .foregroundStyle(Palette.mintDeep)
                        if let left = GameBalance.shiftsToNextJobLevel(shifts: state.shifts(in: job)) {
                            Text("\(left) vagter til næste niveau")
                                .font(.mlCaption)
                                .foregroundStyle(Palette.cocoaSoft)
                        }
                    }
                }
                Spacer(minLength: 0)
            }

            switch status {
            case .available:
                let level = state.jobLevel(job)
                let typical = (0..<GameBalance.customersPerShift).reduce(GameBalance.shiftBonus(job, jobLevel: level)) { total, _ in
                    total + GameBalance.customerPay(job, jobLevel: level, stars: 2)
                }
                HStack(spacing: Spacing.s) {
                    Text("Ca. pr. vagt:")
                        .font(.mlCaption)
                        .foregroundStyle(Palette.cocoaSoft)
                    RewardChips(reward: typical)
                }
                Button {
                    store.startShift(job)
                } label: {
                    Label("Start vagt", systemImage: "play.fill")
                }
                .buttonStyle(.cozy(.success, fullWidth: true))
            case .needsLevel(let level):
                Label("Åbner på niveau \(level)", systemImage: "lock.fill")
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoaSoft)
            case .needsJob(let other, let level):
                let otherName = String(localized: other.displayName)
                Label("Kræver \(otherName) niveau \(level)", systemImage: "lock.fill")
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoaSoft)
            }
        }
        .padding(Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).strokeBorder(Palette.creamDeep, lineWidth: 2))
    }
}

/// A job got a new level: shows the colours and arts learned.
struct JobLevelUpPopup: View {
    let job: JobID
    let level: Int
    @Environment(GameStore.self) private var store
    @State private var appeared = false

    var body: some View {
        let name = String(localized: job.displayName)
        let colors = BeautyColor.allCases.filter { GameBalance.colorJobLevel($0) == level }
        let arts = NailArt.allCases.filter { GameBalance.artJobLevel($0) == level && (job == .nails || $0.isSticker) }
        PopupCard(title: nil, onClose: nil) {
            ZStack {
                SunburstView()
                    .frame(width: 240, height: 240)
                JobIcon(job: job, size: 100)
            }
            .frame(height: 140)
            .scaleEffect(appeared ? 1 : 0.3)

            Text("\(name): niveau \(level)!")
                .font(.mlTitle)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)
            Text("Kunderne betaler nu mere.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoaSoft)

            if !colors.isEmpty || !arts.isEmpty {
                Text("Nyt:")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoaSoft)
                HStack(spacing: Spacing.m) {
                    ForEach(colors) { color in
                        VStack(spacing: Spacing.xxs) {
                            Circle()
                                .fill(color.color)
                                .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                                .frame(width: 40, height: 40)
                            Text(color.displayName)
                                .font(.mlCaption)
                                .foregroundStyle(Palette.cocoa)
                        }
                    }
                    ForEach(arts) { art in
                        VStack(spacing: Spacing.xxs) {
                            NailView(color: .lavender, art: art)
                                .frame(width: 28, height: 40)
                            Text(art.displayName)
                                .font(.mlCaption)
                                .foregroundStyle(Palette.cocoa)
                        }
                    }
                }
            }

            Button("Fedt!") {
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

/// A new job opened (makeup, once the nail salon is good enough).
struct JobUnlockedPopup: View {
    let job: JobID
    @Environment(GameStore.self) private var store
    @State private var appeared = false

    var body: some View {
        let name = String(localized: job.displayName)
        PopupCard(title: nil, onClose: nil) {
            ZStack {
                SunburstView()
                    .frame(width: 240, height: 240)
                JobIcon(job: job, size: 100)
            }
            .frame(height: 140)
            .scaleEffect(appeared ? 1 : 0.3)

            Text("Nyt job: \(name)")
                .font(.mlTitle)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)
            Text("Kør derhen på bykortet. Kunderne betaler mere end i neglesalonen.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoaSoft)
                .multilineTextAlignment(.center)

            Button("Fedt!") {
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

/// Round icon for a job.
struct JobIcon: View {
    let job: JobID
    var size: CGFloat = 48
    var muted = false

    var body: some View {
        Image(systemName: job.icon)
            .font(.system(size: size * 0.42, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Circle().fill(LinearGradient(colors: muted ? [Palette.sand, Palette.cocoaSoft] : [Palette.rose, Palette.coral],
                                                     startPoint: .top, endPoint: .bottom)))
            .overlay(Circle().strokeBorder(.white, lineWidth: size > 60 ? 4 : 2))
            .accessibilityHidden(true)
    }
}
