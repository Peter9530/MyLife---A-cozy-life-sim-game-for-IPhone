#if DEBUG
import SwiftUI

/// Debug-only overview of every design-system piece (Settings → Designsystem).
struct DesignSystemGallery: View {
    @Environment(\.dismiss) private var dismiss
    @State private var demoProgress = 0.35
    @State private var demoCoins = 1250
    @State private var demoToggle = true

    private let swatches: [(String, Color)] = [
        ("cream", Palette.cream), ("creamDeep", Palette.creamDeep), ("sand", Palette.sand),
        ("peach", Palette.peach), ("coral", Palette.coral), ("coralDeep", Palette.coralDeep),
        ("rose", Palette.rose), ("mint", Palette.mint), ("mintDeep", Palette.mintDeep),
        ("sky", Palette.sky), ("skyDeep", Palette.skyDeep), ("lavender", Palette.lavender),
        ("lavenderDeep", Palette.lavenderDeep), ("butter", Palette.butter), ("gold", Palette.gold),
        ("goldDeep", Palette.goldDeep), ("cocoa", Palette.cocoa), ("cocoaSoft", Palette.cocoaSoft),
    ]

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Palette.cream.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    Text(verbatim: "Design system").font(.mlDisplay).foregroundStyle(Palette.cocoa)

                    section("Palette") {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: Spacing.s)], spacing: Spacing.s) {
                            ForEach(swatches, id: \.0) { name, color in
                                VStack(spacing: Spacing.xxs) {
                                    RoundedRectangle(cornerRadius: Radius.s, style: .continuous)
                                        .fill(color)
                                        .frame(height: 48)
                                        .overlay(RoundedRectangle(cornerRadius: Radius.s, style: .continuous).strokeBorder(.white, lineWidth: 2))
                                    Text(verbatim: name).font(.mlCaption).foregroundStyle(Palette.cocoaSoft)
                                }
                            }
                        }
                    }

                    section("Typography") {
                        VStack(alignment: .leading, spacing: Spacing.s) {
                            Text(verbatim: "Display").font(.mlDisplay)
                            Text(verbatim: "Title").font(.mlTitle)
                            Text(verbatim: "Headline").font(.mlHeadline)
                            Text(verbatim: "Body text").font(.mlBody)
                            Text(verbatim: "Caption").font(.mlCaption)
                            Text(verbatim: "1.234.567").font(.mlNumber)
                        }
                        .foregroundStyle(Palette.cocoa)
                    }

                    section("Buttons") {
                        VStack(spacing: Spacing.l) {
                            Button(String(stringLiteral: "Primary")) {}.buttonStyle(.cozy(.primary, fullWidth: true))
                            Button(String(stringLiteral: "Secondary")) {}.buttonStyle(.cozy(.secondary, fullWidth: true))
                            Button(String(stringLiteral: "Success")) {}.buttonStyle(.cozy(.success, fullWidth: true))
                            Button(String(stringLiteral: "Gold")) {}.buttonStyle(.cozy(.gold, fullWidth: true))
                            HStack {
                                HUDButton(systemImage: "basket.fill", title: "Butik", top: Palette.mint, bottom: Palette.mintDeep) {}
                                HUDButton(systemImage: "gearshape.fill", title: "Menu", top: Palette.peach, bottom: Palette.coral) {}
                                CozyToggle(isOn: demoToggle) { demoToggle = $0 }
                            }
                        }
                    }

                    section("Badges & bars") {
                        VStack(alignment: .leading, spacing: Spacing.l) {
                            HStack {
                                LevelBadge(progress: Progression.progress(forTotalXP: Int(demoProgress * 200)))
                                Spacer()
                                CurrencyBadge(amount: demoCoins)
                            }
                            CozyProgressBar(value: demoProgress).frame(height: 18)
                            GoalChip(icon: "gift.fill", text: "Next goal chip")
                            HStack {
                                Button(String(stringLiteral: "+ XP")) { demoProgress = min(1, demoProgress + 0.15) }
                                    .buttonStyle(.cozy(.success))
                                Button(String(stringLiteral: "+ coins")) { demoCoins += 75 }
                                    .buttonStyle(.cozy(.gold))
                            }
                        }
                    }

                    section("Cards & toasts") {
                        VStack(spacing: Spacing.l) {
                            CozyCard {
                                Text(verbatim: "CozyCard content").font(.mlBody).foregroundStyle(Palette.cocoa)
                            }
                            ToastView(icon: "sparkles", text: "Toast message")
                            RibbonTitle(title: "Ribbon")
                        }
                    }
                }
                .padding(Spacing.xl)
            }
            CloseButton { dismiss() }
                .padding(Spacing.l)
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text(verbatim: title).font(.mlTitle).foregroundStyle(Palette.cocoa)
            content()
        }
    }
}

#Preview {
    DesignSystemGallery()
}
#endif
