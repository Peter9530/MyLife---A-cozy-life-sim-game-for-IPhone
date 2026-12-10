import SwiftUI

/// Big, chunky, bouncy button used for every primary action.
struct CozyButtonStyle: ButtonStyle {
    enum Kind {
        case primary, secondary, success, gold

        var top: Color {
            switch self {
            case .primary: Palette.coral
            case .secondary: Palette.sky
            case .success: Palette.mint
            case .gold: Palette.butter
            }
        }

        var bottom: Color {
            switch self {
            case .primary: Palette.coralDeep
            case .secondary: Palette.skyDeep
            case .success: Palette.mintDeep
            case .gold: Palette.gold
            }
        }

        var lip: Color {
            switch self {
            case .primary: Color(hex: 0xC4524A)
            case .secondary: Color(hex: 0x3F86BA)
            case .success: Color(hex: 0x3B8F72)
            case .gold: Palette.goldDeep
            }
        }

        var text: Color {
            self == .gold ? Palette.cocoa : .white
        }
    }

    var kind: Kind = .primary
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        CozyButtonBody(configuration: configuration, kind: kind, fullWidth: fullWidth)
    }
}

private struct CozyButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let kind: CozyButtonStyle.Kind
    let fullWidth: Bool
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(.mlHeadline)
            .foregroundStyle(kind.text)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, 14)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: 54)
            .background {
                Capsule()
                    .fill(LinearGradient(colors: [kind.top, kind.bottom], startPoint: .top, endPoint: .bottom))
                    .overlay(alignment: .top) {
                        Capsule()
                            .fill(.white.opacity(0.35))
                            .frame(height: 12)
                            .padding(.horizontal, 18)
                            .padding(.top, 5)
                    }
                    .shadow(color: kind.lip, radius: 0, x: 0, y: pressed ? 1 : 5)
            }
            .offset(y: pressed ? 4 : 0)
            .scaleEffect(pressed ? 0.96 : 1)
            .opacity(isEnabled ? 1 : 0.5)
            .animation(.spring(response: 0.22, dampingFraction: 0.55), value: pressed)
            .onChange(of: pressed) { _, isPressed in
                if isPressed { UIFeedback.press() }
            }
    }
}

extension ButtonStyle where Self == CozyButtonStyle {
    static var cozy: CozyButtonStyle { CozyButtonStyle() }

    static func cozy(_ kind: CozyButtonStyle.Kind, fullWidth: Bool = false) -> CozyButtonStyle {
        CozyButtonStyle(kind: kind, fullWidth: fullWidth)
    }
}

/// Squishy press feedback for icon buttons and custom-drawn tappables.
struct BouncyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        BouncyPressBody(configuration: configuration)
    }
}

private struct BouncyPressBody: View {
    let configuration: ButtonStyleConfiguration

    var body: some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, isPressed in
                if isPressed { UIFeedback.press() }
            }
    }
}

/// Round HUD button with a label underneath.
struct HUDButton: View {
    let systemImage: String
    let title: LocalizedStringKey
    var top: Color = Palette.coral
    var bottom: Color = Palette.coralDeep
    /// A red dot: something is waiting behind the button.
    var badge = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom))
                    Circle()
                        .fill(.white.opacity(0.3))
                        .frame(width: 34, height: 14)
                        .offset(y: -17)
                    Image(systemName: systemImage)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: bottom.opacity(0.8), radius: 0, x: 0, y: 1.5)
                }
                .frame(width: 58, height: 58)
                .overlay(Circle().strokeBorder(.white.opacity(0.85), lineWidth: 3))
                .cozyShadow(.small)
                .overlay(alignment: .topTrailing) {
                    if badge {
                        Circle()
                            .fill(Palette.coralDeep)
                            .frame(width: 18, height: 18)
                            .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                            .offset(x: 2, y: -2)
                            .transition(.scale)
                            .accessibilityLabel(Text("Ny belønning"))
                    }
                }

                Text(title)
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoa)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(minWidth: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(BouncyPressStyle())
    }
}

/// Small round close (×) button used on popups.
struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(Circle().fill(LinearGradient(colors: [Palette.coral, Palette.coralDeep], startPoint: .top, endPoint: .bottom)))
                .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                .cozyShadow(.small)
                .frame(width: 48, height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(BouncyPressStyle())
        .accessibilityLabel(Text("Luk"))
    }
}
