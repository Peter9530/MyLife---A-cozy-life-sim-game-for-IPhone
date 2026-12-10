import SwiftUI

/// White rounded card used for panels and list items.
struct CozyCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).fill(.white))
            .overlay(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).strokeBorder(Palette.creamDeep, lineWidth: 2))
            .cozyShadow(.small)
    }
}

/// The frame every popup lives in: cream card, ribbon title, optional close button.
struct PopupCard<Content: View>: View {
    var title: LocalizedStringKey?
    var onClose: (() -> Void)?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: Spacing.l) {
            content
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.top, title == nil ? Spacing.xl : 44)
        .padding(.bottom, Spacing.xl)
        .frame(maxWidth: 340)
        .background(RoundedRectangle(cornerRadius: Radius.xl, style: .continuous).fill(Palette.cream))
        .overlay(RoundedRectangle(cornerRadius: Radius.xl, style: .continuous).strokeBorder(.white, lineWidth: 4))
        .overlay(alignment: .top) {
            if let title {
                RibbonTitle(title: title)
                    .offset(y: -22)
            }
        }
        .overlay(alignment: .topTrailing) {
            if let onClose {
                CloseButton(action: onClose)
                    .offset(x: 14, y: -14)
            }
        }
        .cozyShadow(.large)
        .padding(.horizontal, Spacing.xl)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

/// Coral ribbon banner for popup titles.
struct RibbonTitle: View {
    let title: LocalizedStringKey

    var body: some View {
        Text(title)
            .font(.mlTitle)
            .foregroundStyle(.white)
            .shadow(color: Palette.coralDeep, radius: 0, x: 0, y: 2)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, Spacing.s)
            .background(
                Capsule()
                    .fill(LinearGradient(colors: [Palette.coral, Palette.coralDeep], startPoint: .top, endPoint: .bottom))
                    .shadow(color: Color(hex: 0xC4524A), radius: 0, x: 0, y: 4)
            )
            .overlay(Capsule().strokeBorder(.white.opacity(0.9), lineWidth: 3))
    }
}

/// Slowly rotating light rays behind rewards.
struct SunburstView: View {
    var color: Color = Palette.butter
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var spinning = false

    var body: some View {
        RaysShape(count: 14)
            .fill(RadialGradient(colors: [color.opacity(0.95), color.opacity(0)], center: .center, startRadius: 8, endRadius: 120))
            .rotationEffect(.degrees(spinning ? 360 : 0))
            .animation(.linear(duration: 20).repeatForever(autoreverses: false), value: spinning)
            .onAppear { spinning = !reduceMotion }
            .accessibilityHidden(true)
    }
}

struct RaysShape: Shape {
    let count: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = Double(max(rect.width, rect.height) / 2)
        let cx = Double(center.x)
        let cy = Double(center.y)
        let step = (2 * Double.pi) / Double(max(count, 1))
        for index in 0..<count {
            let start = Double(index) * step
            let end = start + step * 0.5
            path.move(to: center)
            path.addLine(to: CGPoint(x: cx + radius * cos(start), y: cy + radius * sin(start)))
            path.addLine(to: CGPoint(x: cx + radius * cos(end), y: cy + radius * sin(end)))
            path.closeSubpath()
        }
        return path
    }
}

/// Small rounded message that slides in from the top.
struct ToastView: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Palette.coralDeep)
            Text(text)
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.leading)
        }
        .padding(.horizontal, Spacing.l)
        .padding(.vertical, Spacing.m)
        .background(Capsule().fill(.white))
        .overlay(Capsule().strokeBorder(Palette.peach, lineWidth: 2))
        .cozyShadow(.medium)
        .padding(.horizontal, Spacing.xl)
    }
}

/// Pill-shaped on/off switch that matches the rest of the UI.
struct CozyToggle: View {
    let isOn: Bool
    let action: (Bool) -> Void

    var body: some View {
        Button {
            action(!isOn)
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule()
                    .fill(isOn ? Palette.mintDeep : Palette.sand)
                    .frame(width: 60, height: 34)
                Circle()
                    .fill(.white)
                    .frame(width: 28, height: 28)
                    .shadow(color: Palette.shadow, radius: 2, x: 0, y: 1)
                    .padding(3)
            }
            .animation(.cozyBounce, value: isOn)
        }
        .buttonStyle(BouncyPressStyle())
        .accessibilityValue(isOn ? Text("Til") : Text("Fra"))
        .accessibilityAddTraits(.isToggle)
    }
}
