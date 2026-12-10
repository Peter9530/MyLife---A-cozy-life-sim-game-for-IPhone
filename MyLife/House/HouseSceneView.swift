import SpriteKit
import SwiftUI

/// Hosts the SpriteKit house scene and keeps it in sync with the game state.
struct HouseSceneView: View {
    @Environment(GameStore.self) private var store
    @State private var scene = HouseScene(size: CGSize(width: 393, height: 852))

    var body: some View {
        SpriteView(scene: scene, preferredFramesPerSecond: 60, options: [.ignoresSiblingOrder])
            .onAppear {
                let store = store
                scene.onEvent = { [weak store] event in
                    store?.handle(event)
                }
                scene.apply(store.houseSnapshot)
            }
            .onChange(of: store.houseSnapshot) { _, snapshot in
                scene.apply(snapshot)
            }
            .accessibilityLabel(Text("Dit hus"))
            // The scene's sprites can't be reached by VoiceOver, so it gets buttons for the same taps.
            .accessibilityChildren {
                VStack {
                    HouseAccessibilityItems()
                }
                .environment(store)
            }
    }
}
