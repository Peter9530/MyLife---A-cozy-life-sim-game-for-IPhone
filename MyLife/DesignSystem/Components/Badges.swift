import SwiftUI
import UIKit

/// Code-drawn coin. Replaceable later by an image named "ui_coin" in the asset catalog.
struct CoinIcon: View {
    var size: CGFloat = 28

    var body: some View {
        if UIImage(named: "ui_coin") != nil {
            Image("ui_coin").resizable().scaledToFit().frame(width: size, height: size)
        } else {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [Palette.butter, Palette.gold], startPoint: .top, endPoint: .bottom))
                Circle()
                    .strokeBorder(Palette.goldDeep, lineWidth: size * 0.09)
                Circle()
                    .inset(by: size * 0.2)
                    .strokeBorder(.white.opacity(0.55), lineWidth: size * 0.05)
                Image(systemName: "heart.fill")
                    .font(.system(size: size * 0.36, weight: .black))
                    .foregroundStyle(Palette.goldDeep)
            }
            .frame(width: size, height: size)
        }
    }
}

/// Code-drawn XP star. Replaceable by an image named "ui_xp".
struct XPIcon: View {
    var size: CGFloat = 28

    var body: some View {
        if UIImage(named: "ui_xp") != nil {
            Image("ui_xp").resizable().scaledToFit().frame(width: size, height: size)
        } else {
            Image(systemName: "star.fill")
                .font(.system(size: size * 0.9, weight: .black))
                .foregroundStyle(LinearGradient(colors: [Palette.lavender, Palette.lavenderDeep], startPoint: .top, endPoint: .bottom))
                .shadow(color: .white.opacity(0.8), radius: 0, x: 0, y: -1)
                .frame(width: size, height: size)
        }
    }
}

/// Coin counter in the HUD. Reports where its icon is so flying coins know where to land.
struct CurrencyBadge: View {
    let amount: Int
    var onIconFrame: ((CGRect) -> Void)? = nil

    var body: some View {
        HStack(spacing: Spacing.xs) {
            CoinIcon(size: 32)
                .phaseAnimator([1.0, 1.22, 1.0], trigger: amount) { content, scale in
                    content.scaleEffect(scale)
                } animation: { _ in
                    .spring(response: 0.16, dampingFraction: 0.5)
                }
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    onIconFrame?(frame)
                }

            Text(amount, format: .number)
                .font(.mlNumber)
                .foregroundStyle(Palette.cocoa)
                .contentTransition(.numericText(value: Double(amount)))
                .animation(.cozyBounce, value: amount)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.leading, Spacing.xxs)
        .padding(.trailing, Spacing.l)
        .padding(.vertical, Spacing.xxs)
        .background(Capsule().fill(.white.opacity(0.94)))
        .overlay(Capsule().strokeBorder(Palette.creamDeep, lineWidth: 2))
        .cozyShadow(.small)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Mønter: \(amount)"))
    }
}

/// Level star + XP bar in the HUD.
struct LevelBadge: View {
    let progress: LevelProgress
    var onStarFrame: ((CGRect) -> Void)? = nil

    var body: some View {
        HStack(spacing: -14) {
            ZStack {
                Image(systemName: "star.fill")
                    .font(.system(size: 52, weight: .black))
                    .foregroundStyle(LinearGradient(colors: [Palette.butter, Palette.gold], startPoint: .top, endPoint: .bottom))
                    .shadow(color: Palette.goldDeep, radius: 0, x: 0, y: 2)
                Text(progress.level, format: .number)
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: Palette.goldDeep, radius: 0, x: 0, y: 1.5)
                    .contentTransition(.numericText(value: Double(progress.level)))
                    .offset(y: 2)
            }
            .frame(width: 58, height: 58)
            .phaseAnimator([1.0, 1.3, 1.0], trigger: progress.level) { content, scale in
                content.scaleEffect(scale)
            } animation: { _ in
                .spring(response: 0.25, dampingFraction: 0.45)
            }
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .global)
            } action: { frame in
                onStarFrame?(frame)
            }
            .zIndex(1)

            VStack(alignment: .leading, spacing: 3) {
                CozyProgressBar(value: progress.fraction, colors: [Palette.lavender, Palette.lavenderDeep])
                    .frame(width: 104, height: 14)
                Group {
                    if progress.isMaxLevel {
                        Text("Maks niveau")
                    } else {
                        Text("\(progress.xpIntoLevel)/\(progress.xpForNextLevel) XP")
                    }
                }
                .font(.mlCaption)
                .foregroundStyle(Palette.cocoaSoft)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
            .padding(.leading, 20)
            .padding(.trailing, Spacing.m)
            .padding(.vertical, Spacing.xs)
            .background(Capsule().fill(.white.opacity(0.94)))
            .overlay(Capsule().strokeBorder(Palette.creamDeep, lineWidth: 2))
            .cozyShadow(.small)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Niveau \(progress.level)"))
    }
}

/// Rounded progress bar with a glossy fill.
struct CozyProgressBar: View {
    var value: Double
    var colors: [Color] = [Palette.mint, Palette.mintDeep]

    var body: some View {
        GeometryReader { geo in
            let clamped = min(max(value, 0), 1)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Palette.creamDeep)
                Capsule()
                    .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                    .overlay(alignment: .top) {
                        Capsule()
                            .fill(.white.opacity(0.4))
                            .frame(height: max(2, geo.size.height * 0.28))
                            .padding(.horizontal, geo.size.height * 0.35)
                            .padding(.top, geo.size.height * 0.14)
                    }
                    .frame(width: max(geo.size.height, geo.size.width * clamped))
                    .opacity(clamped > 0 ? 1 : 0)
            }
        }
        .animation(.cozySoft, value: value)
    }
}

/// Small rounded pill that shows the player's next goal.
struct GoalChip: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Palette.mintDeep))
            Text(text)
                .font(.mlCaption)
                .foregroundStyle(Palette.cocoa)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .padding(.leading, Spacing.xs)
        .padding(.trailing, Spacing.m)
        .padding(.vertical, Spacing.xs)
        .background(Capsule().fill(.white.opacity(0.9)))
        .overlay(Capsule().strokeBorder(Palette.mint, lineWidth: 2))
        .cozyShadow(.small)
    }
}
