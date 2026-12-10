import SwiftUI

/// The town map: tap a place and the car drives there along the roads, then you go inside.
/// Drawn in `TownLayout`'s 390 × 680 design space and scaled to fit the screen.
struct TownMapView: View {
    @Environment(GameStore.self) private var store
    /// Where the car is parked. Every trip to town starts at home.
    @State private var carAt: TownPlace = .home
    /// Which way the parked car faces (radians, 0 = right).
    @State private var heading: Double = 0
    @State private var drive: Drive?

    private struct Drive: Equatable {
        let id = UUID()
        let destination: TownPlace
        let route: [CGPoint]
        let start: Date
        let duration: TimeInterval
    }

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(hex: 0xB9E3A8), Color(hex: 0x9CCF8C)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            GeometryReader { geo in
                let scale = min(geo.size.width / TownLayout.size.width, geo.size.height / TownLayout.size.height)
                ZStack {
                    TownRoads()
                    ForEach(TownPlace.allCases) { place in
                        TownBuilding(place: place, status: store.state.placeStatus(place))
                            .position(TownLayout.building(of: place))
                            .onTapGesture { tap(place) }
                    }
                    car
                }
                .frame(width: TownLayout.size.width, height: TownLayout.size.height)
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .padding(.top, 64)
            .padding(.bottom, 44)

            topBar

            VStack {
                Spacer()
                Text("Tryk på et sted for at køre derhen.")
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoa)
                    .padding(.horizontal, Spacing.l)
                    .padding(.vertical, Spacing.s)
                    .background(Capsule().fill(.white.opacity(0.9)))
                    .padding(.bottom, Spacing.s)
            }
        }
        .task(id: drive?.id) {
            guard let current = drive else { return }
            do {
                try await Task.sleep(for: .seconds(current.duration))
            } catch {
                return
            }
            heading = TownLayout.pose(on: current.route, progress: 1).angle
            carAt = current.destination
            drive = nil
            store.enterPlace(current.destination)
        }
    }

    private var topBar: some View {
        HStack(spacing: Spacing.m) {
            Button {
                store.closeTown()
            } label: {
                Label("Hjem", systemImage: "house.fill")
            }
            .buttonStyle(MiniButtonStyle(kind: .primary))

            Spacer()
            Text("Byen")
                .font(.mlTitle)
                .foregroundStyle(Palette.cocoa)
            Spacer()

            CurrencyBadge(amount: store.displayedCoins)
        }
        .padding(.horizontal, Spacing.l)
        .padding(.top, Spacing.xs)
    }

    private var car: some View {
        TimelineView(.animation(minimumInterval: nil, paused: drive == nil)) { context in
            let pose = carPose(at: context.date)
            CarView(paint: store.state.carPaint)
                .rotationEffect(.radians(pose.angle))
                .position(pose.point)
        }
        .allowsHitTesting(false)
    }

    private func carPose(at date: Date) -> (point: CGPoint, angle: Double) {
        guard let drive else { return (TownLayout.door(of: carAt), heading) }
        let progress = drive.duration > 0 ? date.timeIntervalSince(drive.start) / drive.duration : 1
        return TownLayout.pose(on: drive.route, progress: progress)
    }

    private func tap(_ place: TownPlace) {
        guard drive == nil else { return }
        guard store.state.placeStatus(place) == .open else {
            store.explainLockedPlace(place)
            return
        }
        guard place != carAt else {
            store.enterPlace(place)
            return
        }
        let route = TownLayout.route(from: carAt, to: place)
        drive = Drive(destination: place, route: route, start: .now, duration: TownLayout.driveDuration(for: route))
        store.startDriving()
    }
}

// MARK: - Map pieces

/// Grass, the main road, the four streets and a few trees.
private struct TownRoads: View {
    private let road = Color(hex: 0xD9CFC4)
    private let trees: [CGPoint] = [
        CGPoint(x: 150, y: 236), CGPoint(x: 240, y: 236), CGPoint(x: 150, y: 386), CGPoint(x: 240, y: 386),
        CGPoint(x: 150, y: 536), CGPoint(x: 240, y: 536), CGPoint(x: 30, y: 660), CGPoint(x: 362, y: 660),
        CGPoint(x: 150, y: 84), CGPoint(x: 240, y: 84),
    ]

    var body: some View {
        ZStack {
            // Main road.
            RoundedRectangle(cornerRadius: 17)
                .fill(road)
                .frame(width: 36, height: TownLayout.streetYs[3] - TownLayout.streetYs[0] + 36)
                .position(x: TownLayout.mainRoadX, y: (TownLayout.streetYs[0] + TownLayout.streetYs[3]) / 2)
            ForEach(TownLayout.streetYs, id: \.self) { y in
                RoundedRectangle(cornerRadius: 15)
                    .fill(road)
                    .frame(width: TownLayout.streetMaxX - TownLayout.streetMinX, height: 30)
                    .position(x: (TownLayout.streetMinX + TownLayout.streetMaxX) / 2, y: y)
                // Dashed centre line.
                Path { path in
                    path.move(to: CGPoint(x: TownLayout.streetMinX + 16, y: y))
                    path.addLine(to: CGPoint(x: TownLayout.streetMaxX - 16, y: y))
                }
                .stroke(.white.opacity(0.8), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [8, 10]))
            }
            Path { path in
                path.move(to: CGPoint(x: TownLayout.mainRoadX, y: TownLayout.streetYs[0] + 16))
                path.addLine(to: CGPoint(x: TownLayout.mainRoadX, y: TownLayout.streetYs[3] - 16))
            }
            .stroke(.white.opacity(0.8), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [8, 10]))

            ForEach(trees.indices, id: \.self) { index in
                ZStack {
                    Ellipse()
                        .fill(.black.opacity(0.12))
                        .frame(width: 30, height: 10)
                        .offset(y: 14)
                    Circle()
                        .fill(Color(hex: 0x6FB572))
                        .frame(width: 32, height: 32)
                        .overlay(Circle().strokeBorder(Color(hex: 0x4F9654), lineWidth: 2.5))
                    Circle()
                        .fill(.white.opacity(0.25))
                        .frame(width: 10, height: 10)
                        .offset(x: -6, y: -7)
                }
                .position(trees[index])
            }
        }
        .frame(width: TownLayout.size.width, height: TownLayout.size.height)
        .allowsHitTesting(false)
    }
}

/// A building on the map with its sign. Closed places are grey with a padlock.
private struct TownBuilding: View {
    let place: TownPlace
    let status: PlaceStatus

    var body: some View {
        let isOpen = status == .open
        let wall = Color(hex: place.colorHex)
        ZStack(alignment: .top) {
            // Roof.
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(hex: 0xE2675A))
                .frame(width: 104, height: 24)
            // Walls.
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(wall)
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.white, lineWidth: 3))
                .frame(width: 92, height: 66)
                .padding(.top, 18)
            // Sign.
            Image(systemName: place.icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Palette.cocoa)
                .frame(width: 34, height: 34)
                .background(Circle().fill(.white))
                .padding(.top, 26)
            // Name.
            Text(place.displayName)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.cocoa)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(.white.opacity(0.92)))
                .frame(width: 100)
                .padding(.top, 64)
        }
        .frame(width: 104, height: 86)
        .saturation(isOpen ? 1 : 0.15)
        .opacity(isOpen ? 1 : 0.8)
        .overlay(alignment: .topTrailing) {
            if !isOpen {
                Image(systemName: "lock.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Palette.cocoaSoft))
                    .offset(x: 4, y: -4)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(place.displayName))
        .accessibilityAddTraits(.isButton)
    }
}

/// The player's little car, seen from above, facing right.
struct CarView: View {
    let paint: CarPaint
    var length: CGFloat = 46

    var body: some View {
        let width = length * 0.58
        let paintColor = Color(hex: paint.hex)
        ZStack {
            // Wheels.
            ForEach([-0.28, 0.28], id: \.self) { x in
                ForEach([-1.0, 1.0], id: \.self) { side in
                    Capsule()
                        .fill(Color(hex: 0x3B2F2A))
                        .frame(width: length * 0.2, height: width * 0.2)
                        .offset(x: length * x, y: side * width * 0.46)
                }
            }
            RoundedRectangle(cornerRadius: length * 0.2, style: .continuous)
                .fill(paintColor)
                .overlay(RoundedRectangle(cornerRadius: length * 0.2, style: .continuous).strokeBorder(.white.opacity(0.7), lineWidth: 1.5))
                .frame(width: length, height: width)
            // Windscreen (front = right) and rear window.
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: 0xCDEBFA))
                .frame(width: length * 0.16, height: width * 0.7)
                .offset(x: length * 0.17)
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: 0xCDEBFA))
                .frame(width: length * 0.1, height: width * 0.6)
                .offset(x: -length * 0.28)
            // Roof.
            RoundedRectangle(cornerRadius: 5)
                .fill(.white.opacity(0.25))
                .frame(width: length * 0.3, height: width * 0.62)
                .offset(x: -length * 0.04)
            // Headlights.
            ForEach([-1.0, 1.0], id: \.self) { side in
                Circle()
                    .fill(Palette.butter)
                    .frame(width: width * 0.16, height: width * 0.16)
                    .offset(x: length * 0.46, y: side * width * 0.3)
            }
        }
        .frame(width: length, height: length)
        .shadow(color: .black.opacity(0.2), radius: 2, x: 0, y: 2)
        .accessibilityHidden(true)
    }
}
