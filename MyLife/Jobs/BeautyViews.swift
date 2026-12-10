import SwiftUI

extension BeautyColor {
    var color: Color { Color(hex: hex) }
}

/// One nail: polish (or bare) and an optional art.
struct NailView: View {
    let color: BeautyColor?
    let art: NailArt?

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let shape = RoundedRectangle(cornerRadius: size.width * 0.45, style: .continuous)
            ZStack {
                shape.fill(color?.color ?? Color(hex: 0xF7E4DC))
                if let art {
                    NailArtMark(art: art, size: size)
                }
                // Shine.
                Capsule()
                    .fill(.white.opacity(0.45))
                    .frame(width: size.width * 0.16, height: size.height * 0.4)
                    .offset(x: -size.width * 0.24, y: -size.height * 0.12)
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(color.map { Color(hex: $0.hex).opacity(0.6) } ?? Color(hex: 0xE2C2B6), lineWidth: 1.5))
        }
    }
}

/// The art painted on a nail, sized to the nail.
private struct NailArtMark: View {
    let art: NailArt
    let size: CGSize

    var body: some View {
        let ink = Color.white
        switch art {
        case .dots:
            VStack(spacing: size.height * 0.08) {
                ForEach(0..<3, id: \.self) { _ in
                    Circle().fill(ink).frame(width: size.width * 0.22, height: size.width * 0.22)
                }
            }
            .shadow(color: .black.opacity(0.2), radius: 0.5)
        case .heart:
            Image(systemName: "heart.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(ink)
                .frame(width: size.width * 0.6)
                .shadow(color: .black.opacity(0.2), radius: 0.5)
        case .stripe:
            Rectangle()
                .fill(ink)
                .frame(width: size.width * 1.6, height: size.height * 0.16)
                .rotationEffect(.degrees(-35))
        case .tip:
            VStack {
                Capsule()
                    .fill(ink)
                    .frame(height: size.height * 0.28)
                Spacer()
            }
        case .star:
            Image(systemName: "star.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(Palette.butter)
                .frame(width: size.width * 0.66)
                .shadow(color: Palette.goldDeep, radius: 0.5)
        }
    }
}

/// A hand with five nails, drawn in a 260 × 260 box and scaled to `size`.
/// With `onTapNail`, tapping a finger paints its nail.
struct HandView: View {
    let design: NailDesign
    var size: CGFloat = 260
    var skin: Color = Color(hex: 0xF4CDB4)
    var onTapNail: ((Int) -> Void)?

    private struct Finger {
        let x: CGFloat
        let top: CGFloat
        let length: CGFloat
        let width: CGFloat
        let angle: Double
    }

    /// Thumb first.
    private let fingers: [Finger] = [
        Finger(x: 50, top: 108, length: 92, width: 40, angle: -38),
        Finger(x: 98, top: 28, length: 126, width: 38, angle: -6),
        Finger(x: 140, top: 12, length: 136, width: 40, angle: 0),
        Finger(x: 182, top: 28, length: 124, width: 38, angle: 6),
        Finger(x: 220, top: 66, length: 98, width: 32, angle: 14),
    ]

    var body: some View {
        ZStack {
            // Sleeve and palm.
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Palette.lavender)
                .frame(width: 150, height: 40)
                .position(x: 150, y: 246)
            RoundedRectangle(cornerRadius: 56, style: .continuous)
                .fill(skin)
                .overlay(RoundedRectangle(cornerRadius: 56, style: .continuous).strokeBorder(skin.opacity(0.55), lineWidth: 2))
                .frame(width: 168, height: 140)
                .position(x: 150, y: 176)

            ForEach(fingers.indices, id: \.self) { index in
                finger(index)
            }
        }
        .frame(width: 260, height: 260)
        .scaleEffect(size / 260)
        .frame(width: size, height: size)
    }

    private func finger(_ index: Int) -> some View {
        let finger = fingers[index]
        return ZStack(alignment: .top) {
            Capsule()
                .fill(skin)
                .overlay(Capsule().strokeBorder(Color.black.opacity(0.08), lineWidth: 2))
            NailView(color: design.colors[index], art: design.arts[index])
                .frame(width: finger.width * 0.72, height: finger.length * 0.34)
                .padding(.top, finger.width * 0.14)
        }
        .frame(width: finger.width, height: finger.length)
        .contentShape(Capsule())
        .rotationEffect(.degrees(finger.angle), anchor: .bottom)
        .position(x: finger.x, y: finger.top + finger.length / 2)
        .onTapGesture {
            onTapNail?(index)
        }
        .allowsHitTesting(onTapNail != nil)
        .accessibilityElement()
        .accessibilityLabel(Text("Negl \(index + 1)"))
        .accessibilityAddTraits(onTapNail != nil ? .isButton : [])
    }
}

/// A face for the makeup job, drawn in a 260 × 260 box and scaled to `size`.
/// With `onTapZone`, tapping the eyes, cheeks or lips applies the current tool.
struct FaceView: View {
    let look: MakeupLook
    var size: CGFloat = 260
    var skin: Color = Color(hex: 0xF4CDB4)
    var hair: Color = Color(hex: 0x8B5A3C)
    var onTapZone: ((MakeupZone) -> Void)?

    var body: some View {
        ZStack {
            // Hair behind the face.
            Ellipse()
                .fill(hair)
                .frame(width: 226, height: 236)
                .position(x: 130, y: 128)

            Ellipse()
                .fill(skin)
                .overlay(Ellipse().strokeBorder(Color.black.opacity(0.08), lineWidth: 2))
                .frame(width: 168, height: 196)
                .position(x: 130, y: 142)

            // Fringe.
            Ellipse()
                .fill(hair)
                .frame(width: 176, height: 84)
                .position(x: 130, y: 52)

            eyes
            cheeks
            lips
        }
        .frame(width: 260, height: 260)
        .scaleEffect(size / 260)
        .frame(width: size, height: size)
    }

    private var eyes: some View {
        ZStack {
            ForEach([CGFloat(98), 162], id: \.self) { x in
                ZStack {
                    Ellipse()
                        .fill(look.eyes?.color ?? skin)
                        .opacity(look.eyes == nil ? 0 : 0.9)
                        .frame(width: 46, height: 30)
                        .offset(y: -8)
                    Ellipse()
                        .fill(.white)
                        .frame(width: 30, height: 20)
                    Circle()
                        .fill(Palette.cocoa)
                        .frame(width: 13, height: 13)
                        .offset(y: 1)
                }
                .position(x: x, y: 126)
            }
        }
        .frame(width: 260, height: 260)
        .contentShape(Rectangle().path(in: CGRect(x: 62, y: 96, width: 136, height: 56)))
        .onTapGesture { onTapZone?(.eyes) }
        .allowsHitTesting(onTapZone != nil)
        .accessibilityElement()
        .accessibilityLabel(Text("Øjne"))
    }

    private var cheeks: some View {
        ZStack {
            ForEach([CGFloat(84), 176], id: \.self) { x in
                Circle()
                    .fill(Palette.rose)
                    .opacity(look.blush ? 0.75 : 0)
                    .frame(width: 36, height: 30)
                    .position(x: x, y: 168)
            }
            if let sticker = look.sticker {
                Image(systemName: sticker == .heart ? "heart.fill" : "star.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(sticker == .heart ? Palette.coral : Palette.gold)
                    .shadow(color: .white, radius: 0, x: 1, y: 1)
                    .position(x: 184, y: 160)
            }
        }
        .frame(width: 260, height: 260)
        .contentShape(CheekShape())
        .onTapGesture { onTapZone?(.cheeks) }
        .allowsHitTesting(onTapZone != nil)
        .accessibilityElement()
        .accessibilityLabel(Text("Kinder"))
    }

    private var lips: some View {
        Capsule()
            .fill(look.lips?.color ?? Color(hex: 0xE59A8C))
            .overlay(Capsule().fill(.white.opacity(0.35)).frame(width: 18, height: 5).offset(x: -8, y: -4))
            .frame(width: 58, height: 22)
            .position(x: 130, y: 200)
            .frame(width: 260, height: 260)
            .contentShape(Rectangle().path(in: CGRect(x: 92, y: 182, width: 76, height: 38)))
            .onTapGesture { onTapZone?(.lips) }
            .allowsHitTesting(onTapZone != nil)
            .accessibilityElement()
            .accessibilityLabel(Text("Læber"))
    }
}

/// Tap area for both cheeks.
private struct CheekShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addEllipse(in: CGRect(x: 56, y: 140, width: 56, height: 56))
        path.addEllipse(in: CGRect(x: 148, y: 140, width: 56, height: 56))
        return path
    }
}
