import SwiftUI

/// Layers, back to front: house scene, HUD, flying rewards, popups, toasts.
struct RootView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var store = store
        ZStack {
            Palette.sky.ignoresSafeArea()

            HouseSceneView()
                .ignoresSafeArea()

            HUDView()

            RewardFlightLayer()
                .ignoresSafeArea()

            PopupHost()

            // Above popups, so "not enough coins" is visible while shopping.
            toastLayer
        }
        .onAppear {
            AudioManager.shared.playMusic(.home)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { store.saveNow() }
        }
        #if DEBUG
        .fullScreenCover(isPresented: $store.showsDesignGallery) {
            DesignSystemGallery()
        }
        #endif
    }

    private var toastLayer: some View {
        VStack {
            if let toast = store.toast {
                ToastView(icon: toast.icon, text: toast.text)
                    .id(toast.id)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 118)
            }
            Spacer()
        }
        .animation(.cozyBounce, value: store.toast)
        .allowsHitTesting(false)
    }
}

#Preview {
    RootView()
        .environment(GameStore.preview())
}
