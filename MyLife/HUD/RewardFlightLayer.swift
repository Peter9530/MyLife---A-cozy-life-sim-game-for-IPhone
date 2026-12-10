import SwiftUI

/// Draws coins and XP stars flying from where they were earned to the HUD.
/// Lives in window coordinates (ignores safe areas) so positions match the SpriteKit scene.
struct RewardFlightLayer: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ZStack {
            ForEach(store.flights) { flight in
                RewardFlightView(flight: flight) {
                    store.flightLanded(flight.id)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }
}

private struct RewardFlightView: View {
    enum Phase { case start, burst, landed }

    let flight: RewardFlight
    let onLanded: () -> Void
    private let scatter: [CGSize]
    /// With Reduce Motion the coins and stars just pop up at the HUD instead of flying across the screen.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: Phase = .start

    init(flight: RewardFlight, onLanded: @escaping () -> Void) {
        self.flight = flight
        self.onLanded = onLanded
        var generator = SystemRandomNumberGenerator()
        scatter = (0..<flight.pieces).map { index in
            let base = Double(index) / Double(max(flight.pieces, 1)) * 2 * Double.pi
            let angle = base + Double.random(in: -0.4...0.4, using: &generator)
            let radius = Double.random(in: 38...72, using: &generator)
            return CGSize(width: cos(angle) * radius, height: sin(angle) * radius - 20)
        }
    }

    var body: some View {
        ZStack {
            ForEach(0..<flight.pieces, id: \.self) { index in
                icon
                    .scaleEffect(scale)
                    .position(position(for: index))
                    .animation(animation(for: index), value: phase)
            }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(20))
            phase = .burst
            try? await Task.sleep(for: .milliseconds(340))
            phase = .landed
            let travel = 480 + 45 * flight.pieces
            try? await Task.sleep(for: .milliseconds(travel))
            onLanded()
        }
    }

    @ViewBuilder
    private var icon: some View {
        switch flight.kind {
        case .coins: CoinIcon(size: 30)
        case .xp: XPIcon(size: 28)
        }
    }

    private var scale: CGFloat {
        switch phase {
        case .start: 0.3
        case .burst: 1.1
        case .landed: 0.75
        }
    }

    private func position(for index: Int) -> CGPoint {
        if reduceMotion { return flight.target }
        switch phase {
        case .start:
            return flight.origin
        case .burst:
            let offset = scatter[index]
            return CGPoint(x: flight.origin.x + offset.width, y: flight.origin.y + offset.height)
        case .landed:
            return flight.target
        }
    }

    private func animation(for index: Int) -> Animation {
        switch phase {
        case .start, .burst:
            .spring(response: 0.32, dampingFraction: 0.6)
        case .landed:
            .easeIn(duration: 0.42).delay(Double(index) * 0.045)
        }
    }
}
