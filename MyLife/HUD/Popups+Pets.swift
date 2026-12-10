import SwiftUI

/// Shown once, right after the welcome gift: the player picks their first pet.
struct ChoosePetPopup: View {
    @Environment(GameStore.self) private var store

    private let rows: [[PetKind]] = [[.cat, .dog], [.rabbit, .guineaPig]]

    var body: some View {
        PopupCard(title: "Vælg et kæledyr", onClose: nil) {
            Text("Hvem skal flytte ind hos dig? De andre kommer, når huset bliver større.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)

            VStack(spacing: Spacing.m) {
                ForEach(rows, id: \.self) { row in
                    HStack(spacing: Spacing.m) {
                        ForEach(row) { pet in
                            PetChoiceButton(pet: pet) {
                                store.choosePet(pet)
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct PetChoiceButton: View {
    let pet: PetKind
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.xxs) {
                PetPortrait(pet: pet, height: 64)
                    .frame(height: 70)
                Text(pet.petName)
                    .font(.mlHeadline)
                    .foregroundStyle(Palette.cocoa)
                Text(pet.displayName)
                    .font(.mlCaption)
                    .foregroundStyle(Palette.cocoaSoft)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.m)
            .background(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).fill(.white))
            .overlay(RoundedRectangle(cornerRadius: Radius.l, style: .continuous).strokeBorder(Palette.peach, lineWidth: 3))
            .cozyShadow(.small)
        }
        .buttonStyle(BouncyPressStyle())
    }
}

/// A new pet moved in because a new room opened.
struct PetArrivedPopup: View {
    let pet: PetKind
    @Environment(GameStore.self) private var store
    @State private var appeared = false

    var body: some View {
        let name = String(localized: pet.petName)
        PopupCard(title: nil, onClose: nil) {
            ZStack {
                SunburstView()
                    .frame(width: 240, height: 240)
                PetPortrait(pet: pet, height: 110)
            }
            .frame(height: 140)
            .scaleEffect(appeared ? 1 : 0.3)

            Text("\(name) er flyttet ind!")
                .font(.mlTitle)
                .foregroundStyle(Palette.cocoa)
                .multilineTextAlignment(.center)
            Text("Huset er blevet større, så der er plads til en ny ven.")
                .font(.mlBody)
                .foregroundStyle(Palette.cocoaSoft)
                .multilineTextAlignment(.center)

            Button("Velkommen!") {
                store.dismissPopup()
            }
            .buttonStyle(.cozy(.gold, fullWidth: true))
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.55).delay(0.05)) {
                appeared = true
            }
        }
    }
}

/// The pet's code-drawn sprite (or its final art) for SwiftUI.
struct PetPortrait: View {
    let pet: PetKind
    var height: CGFloat = 80

    var body: some View {
        Image(uiImage: HouseArt.petImage(pet))
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(height: height)
            .accessibilityLabel(Text(pet.displayName))
    }
}
