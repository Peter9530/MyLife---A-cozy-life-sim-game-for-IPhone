import SwiftUI

/// Layers, back to front: house scene, HUD, town map, job screen, flying rewards, popups, toasts.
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

            if store.showsTown {
                TownMapView()
                    .transition(.move(edge: .trailing))
            }

            if store.showsFarm {
                FarmView()
                    .transition(.move(edge: .trailing))
            }

            if store.showsZoo {
                ZooView()
                    .transition(.move(edge: .trailing))
            }

            if let friend = store.visitingFriend {
                FriendHouseView(friend: friend)
                    .transition(.move(edge: .trailing))
            }

            if let shift = store.activeShift {
                JobScreen(shift: shift)
                    .transition(.move(edge: .bottom))
            }

            RewardFlightLayer()
                .ignoresSafeArea()

            PopupHost()

            // Above popups, so "not enough coins" is visible while shopping.
            toastLayer
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: store.activeShift == nil)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: store.showsTown)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: store.visitingFriend)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: store.showsFarm)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: store.showsZoo)
        .onAppear {
            AudioManager.shared.playMusic(.home)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                store.refreshDailyTasks()
            } else {
                store.saveNow()
            }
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
