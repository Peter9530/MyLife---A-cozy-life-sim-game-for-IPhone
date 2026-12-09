import UIKit

enum HapticEvent: Sendable {
    case light, medium, heavy, selection, success, warning
}

/// Thin wrapper around UIKit's feedback generators, gated by the player's setting.
@MainActor
enum Haptics {
    static var isEnabled = true

    static func play(_ event: HapticEvent) {
        guard isEnabled else { return }
        switch event {
        case .light: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .medium: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .heavy: UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case .selection: UISelectionFeedbackGenerator().selectionChanged()
        case .success: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning: UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
    }
}

/// Everything the game logic can "say" to the player's senses.
/// Injected into `GameStore` so tests can run silently.
@MainActor
protocol FeedbackPlaying {
    func play(_ sound: SoundEffect)
    func haptic(_ event: HapticEvent)
    func apply(_ settings: GameSettings)
}

@MainActor
struct LiveFeedback: FeedbackPlaying {
    func play(_ sound: SoundEffect) {
        AudioManager.shared.play(sound)
    }

    func haptic(_ event: HapticEvent) {
        Haptics.play(event)
    }

    func apply(_ settings: GameSettings) {
        AudioManager.shared.soundEnabled = settings.soundOn
        AudioManager.shared.setMusicEnabled(settings.musicOn)
        Haptics.isEnabled = settings.hapticsOn
    }
}

@MainActor
struct SilentFeedback: FeedbackPlaying {
    func play(_ sound: SoundEffect) {}
    func haptic(_ event: HapticEvent) {}
    func apply(_ settings: GameSettings) {}
}

/// Shared press feedback for buttons (sound + light tap).
@MainActor
enum UIFeedback {
    static func press() {
        Haptics.play(.light)
        AudioManager.shared.play(.tap)
    }
}
