import SwiftUI

/// "Opgaver": today's three tasks with a bonus chest, and the long-term goals.
struct TasksPopup: View {
    private enum Tab { case today, goals }

    @Environment(GameStore.self) private var store
    @State private var tab: Tab = .today

    var body: some View {
        PopupCard(title: "Opgaver", onClose: { store.dismissPopup() }) {
            HStack(spacing: Spacing.xs) {
                tabButton("I dag", tab: .today, dot: hasDailyNews)
                tabButton("Mål", tab: .goals, dot: hasGoalNews)
            }
            .padding(Spacing.xxs)
            .background(Capsule().fill(Palette.creamDeep))

            ScrollView {
                VStack(spacing: Spacing.s) {
                    switch tab {
                    case .today:
                        dailyList
                    case .goals:
                        ForEach(Achievement.allCases) { achievement in
                            AchievementRow(achievement: achievement)
                        }
                    }
                }
                .padding(.vertical, Spacing.xxs)
            }
            .frame(height: 360)
            .scrollIndicators(.hidden)
        }
    }

    private var hasDailyNews: Bool {
        let today = store.today
        return store.state.todaysTasks(today: today).contains { $0.isDone && !$0.claimed }
            || store.state.canOpenDailyChest(today: today)
    }

    private var hasGoalNews: Bool {
        Achievement.allCases.contains { store.state.canClaimAchievement($0) }
    }

    @ViewBuilder
    private var dailyList: some View {
        let tasks = store.state.todaysTasks(today: store.today)
        if tasks.isEmpty {
            Text("Ingen opgaver i dag. Kom igen i morgen!")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoaSoft)
                .multilineTextAlignment(.center)
                .padding(.vertical, Spacing.xl)
        } else {
            ForEach(tasks) { task in
                DailyTaskRow(task: task)
            }
            DailyChestCard(claimed: tasks.filter { $0.claimed }.count, total: tasks.count)
            Text("Nye opgaver hver dag")
                .font(.mlCaption)
                .foregroundStyle(Palette.cocoaSoft)
        }
    }

    private func tabButton(_ title: LocalizedStringKey, tab: Tab, dot: Bool) -> some View {
        Button {
            withAnimation(.cozyBounce) { self.tab = tab }
        } label: {
            HStack(spacing: Spacing.xxs) {
                Text(title)
                if dot {
                    Circle()
                        .fill(Palette.coralDeep)
                        .frame(width: 8, height: 8)
                }
            }
            .font(.mlHeadline)
            .foregroundStyle(self.tab == tab ? Palette.cocoa : Palette.cocoaSoft)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.xs)
            .background(Capsule().fill(self.tab == tab ? Color.white : Color.clear))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Rows

private struct DailyTaskRow: View {
    let task: DailyTask
    @Environment(GameStore.self) private var store
    @State private var buttonFrame: CGRect = .zero

    var body: some View {
        let reward = GameBalance.dailyTaskReward(level: store.state.level)
        TaskRowLayout(icon: task.kind.icon, tint: task.claimed ? Palette.mintDeep : Palette.lavenderDeep) {
            Text(task.kind.title(target: task.target))
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
                .fixedSize(horizontal: false, vertical: true)
            ProgressLine(value: task.progress, target: task.target)
            SmallReward(reward: reward)
        } action: {
            if task.claimed {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(Palette.mintDeep)
                    .accessibilityLabel(Text("Hentet"))
            } else if task.isDone {
                Button("Hent") {
                    store.claimDailyTask(task.kind, from: origin)
                }
                .buttonStyle(MiniButtonStyle(kind: .gold))
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    buttonFrame = frame
                }
            }
        }
    }

    private var origin: CGPoint? {
        buttonFrame == .zero ? nil : CGPoint(x: buttonFrame.midX, y: buttonFrame.midY)
    }
}

private struct DailyChestCard: View {
    let claimed: Int
    let total: Int
    @Environment(GameStore.self) private var store
    @State private var buttonFrame: CGRect = .zero

    var body: some View {
        let state = store.state
        let today = store.today
        let isOpen = state.dailyChestIsOpen(today: today)
        let canOpen = state.canOpenDailyChest(today: today)
        HStack(spacing: Spacing.m) {
            Image(systemName: isOpen ? "shippingbox" : "shippingbox.fill")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(Circle().fill(LinearGradient(colors: [Palette.gold, Palette.goldDeep], startPoint: .top, endPoint: .bottom)))
            VStack(alignment: .leading, spacing: 2) {
                Text("Dagens kiste")
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoa)
                if isOpen {
                    Text("Åbnet. Ny kiste i morgen!")
                        .font(.mlCaption)
                        .foregroundStyle(Palette.mintDeep)
                } else {
                    Text("Hent alle opgaver (\(claimed)/\(total))")
                        .font(.mlCaption)
                        .foregroundStyle(Palette.cocoaSoft)
                    SmallReward(reward: GameBalance.dailyChestReward(level: state.level))
                }
            }
            Spacer(minLength: Spacing.xs)
            if canOpen {
                Button("Åbn") {
                    let origin = buttonFrame == .zero ? nil : CGPoint(x: buttonFrame.midX, y: buttonFrame.midY)
                    store.openDailyChest(from: origin)
                }
                .buttonStyle(MiniButtonStyle(kind: .gold))
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    buttonFrame = frame
                }
            }
        }
        .padding(Spacing.m)
        .background(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).fill(Palette.butter.opacity(0.45)))
        .overlay(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).strokeBorder(Palette.gold, lineWidth: 2))
    }
}

private struct AchievementRow: View {
    let achievement: Achievement
    @Environment(GameStore.self) private var store
    @State private var buttonFrame: CGRect = .zero

    var body: some View {
        let state = store.state
        let steps = GameBalance.achievementSteps(achievement)
        let claimed = state.claimedSteps(achievement)
        let count = state.achievementCount(achievement)
        let target = state.nextAchievementTarget(achievement) ?? steps.last ?? 1
        TaskRowLayout(icon: achievement.icon, tint: claimed == steps.count ? Palette.mintDeep : Palette.coral) {
            Text(achievement.title(target: target))
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Spacing.xxs) {
                ForEach(steps.indices, id: \.self) { index in
                    Image(systemName: index < claimed ? "star.fill" : "star")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(index < claimed ? Palette.gold : Palette.sand)
                }
            }
            if claimed < steps.count {
                ProgressLine(value: count, target: target)
                SmallReward(reward: GameBalance.achievementReward(step: claimed + 1))
            }
        } action: {
            if claimed == steps.count {
                Text("Klaret!")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.mintDeep)
            } else if state.canClaimAchievement(achievement) {
                Button("Hent") {
                    let origin = buttonFrame == .zero ? nil : CGPoint(x: buttonFrame.midX, y: buttonFrame.midY)
                    store.claimAchievement(achievement, from: origin)
                }
                .buttonStyle(MiniButtonStyle(kind: .gold))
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

private struct TaskRowLayout<Info: View, Action: View>: View {
    let icon: String
    let tint: Color
    @ViewBuilder var info: Info
    @ViewBuilder var action: Action

    var body: some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Circle().fill(tint))
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                info
            }
            Spacer(minLength: Spacing.xs)
            action
        }
        .padding(Spacing.m)
        .background(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).fill(.white))
    }
}

private struct ProgressLine: View {
    let value: Int
    let target: Int

    var body: some View {
        HStack(spacing: Spacing.xs) {
            CozyProgressBar(value: Double(min(value, target)) / Double(max(target, 1)))
                .frame(height: 10)
            Text("\(min(value, target))/\(target)")
                .font(.mlCaption)
                .monospacedDigit()
                .foregroundStyle(Palette.cocoaSoft)
        }
    }
}

/// Coins and XP in one compact line.
private struct SmallReward: View {
    let reward: Reward

    var body: some View {
        HStack(spacing: Spacing.s) {
            if reward.coins > 0 {
                HStack(spacing: 2) {
                    CoinIcon(size: 16)
                    Text("+\(reward.coins)")
                }
            }
            if reward.xp > 0 {
                HStack(spacing: 2) {
                    XPIcon(size: 16)
                    Text("+\(reward.xp)")
                }
            }
        }
        .font(.mlCaption)
        .monospacedDigit()
        .foregroundStyle(Palette.cocoa)
    }
}
