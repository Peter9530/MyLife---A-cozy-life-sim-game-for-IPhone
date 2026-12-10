import SwiftUI

/// VoiceOver's way into the SpriteKit house: one element per thing that can be tapped there,
/// doing exactly what a tap in the scene does.
struct HouseAccessibilityItems: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let snapshot = store.houseSnapshot
        if snapshot.showsWelcomeGift {
            Button("Åbn velkomstgaven") {
                store.claimWelcomeGift(from: nil)
            }
        }
        ForEach(snapshot.guests, id: \.guest) { visit in
            let name = String(localized: visit.guest.name)
            Button("\(name) venter på dig") {
                store.tapGuest(visit.guest)
            }
        }
        ForEach(RoomID.allCases, id: \.self) { room in
            roomItems(room, state: snapshot.rooms[room], kitchenIsOpen: snapshot.kitchenIsOpen)
        }
        ForEach(snapshot.pets, id: \.self) { pet in
            let name = String(localized: pet.displayName)
            Button("Klap \(name)") {
                store.petPet(pet)
            }
        }
    }

    @ViewBuilder
    private func roomItems(_ room: RoomID, state: RoomVisualState?, kitchenIsOpen: Bool) -> some View {
        let roomName = String(localized: room.displayName)
        switch state {
        case .locked(let level)?:
            Button("\(roomName): åbner på niveau \(level)") {
                store.tapLockedRoom(room, at: nil)
            }
        case .unlockable(let cost)?:
            Button("Åbn \(roomName) for \(cost) mønter") {
                store.tapLockedRoom(room, at: nil)
            }
        case .open?:
            ForEach(HouseObjectID.objects(in: room), id: \.self) { object in
                objectItem(object, roomName: roomName, kitchenIsOpen: kitchenIsOpen)
            }
        case nil:
            EmptyView()
        }
    }

    @ViewBuilder
    private func objectItem(_ object: HouseObjectID, roomName: String, kitchenIsOpen: Bool) -> some View {
        let name = String(localized: object.displayName)
        switch store.state.stage(of: object) {
        case .dirty:
            Button("\(name) i \(roomName): skal gøres rent") {
                store.tapObject(object, at: nil)
            }
            .accessibilityHint(Text("Tryk flere gange for at skrubbe"))
        case .clean:
            Button("\(name) i \(roomName): kan repareres") {
                store.tapObject(object, at: nil)
            }
        case .repaired:
            if object == .stove && kitchenIsOpen {
                Button("\(name): lav mad") {
                    store.tapObject(object, at: nil)
                }
            } else {
                Text("\(name) i \(roomName): sat i stand")
            }
        }
    }
}
