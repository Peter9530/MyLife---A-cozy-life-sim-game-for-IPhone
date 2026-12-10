import SwiftUI

/// The garage on the town map: new paint for the car (cosmetic, gives a little XP).
struct GaragePopup: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        PopupCard(title: "Garage", onClose: { store.dismissPopup() }) {
            CarView(paint: store.state.carPaint, length: 120)
                .frame(height: 90)
                .animation(.cozyBounce, value: store.state.carPaint)

            Text("Giv bilen en ny farve.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoa)

            ScrollView {
                VStack(spacing: Spacing.s) {
                    ForEach(CarPaint.allCases) { paint in
                        CarPaintRow(paint: paint)
                    }
                }
                .padding(.vertical, Spacing.xxs)
            }
            .frame(height: 300)
            .scrollIndicators(.hidden)
        }
    }
}

private struct CarPaintRow: View {
    let paint: CarPaint
    @Environment(GameStore.self) private var store
    @State private var buttonFrame: CGRect = .zero

    var body: some View {
        let status = store.state.carPaintStatus(paint)
        ShopRow {
            CarView(paint: paint, length: 48)
                .frame(width: 52, height: 40)
        } info: {
            Text(paint.displayName)
                .font(.mlHeadline)
                .foregroundStyle(Palette.cocoa)
            if GameBalance.carPaintXP(paint) > 0 {
                Text("+\(GameBalance.carPaintXP(paint)) XP")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.lavenderDeep)
            }
        } action: {
            switch status {
            case .selected:
                Label("Valgt", systemImage: "checkmark.circle.fill")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.mintDeep)
            case .owned:
                Button("Vælg") {
                    store.selectCarPaint(paint)
                }
                .buttonStyle(MiniButtonStyle(kind: .secondary))
            case .needsLevel(let level):
                LockedLabel(text: "Niveau \(level)")
            case .available(let cost):
                Button {
                    let origin = buttonFrame == .zero ? nil : CGPoint(x: buttonFrame.midX, y: buttonFrame.midY)
                    store.buyCarPaint(paint, from: origin)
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
