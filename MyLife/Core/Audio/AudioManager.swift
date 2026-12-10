import AVFoundation

enum SoundEffect: String, CaseIterable, Sendable {
    case tap, pop, coin, sparkle, levelUp, error, unlock, scrub, repair, pet
}

enum MusicTrack: String, Sendable {
    case home
}

/// Plays sound effects and background music.
///
/// To replace a placeholder sound, add a file named `sfx_<name>.(caf|wav|m4a|mp3)`
/// (for example `sfx_coin.wav`) anywhere in the MyLife folder. Music: `music_<track>.(m4a|mp3)`.
/// Without a file, effects are synthesized as soft bell tones and music stays silent.
@MainActor
final class AudioManager {
    static let shared = AudioManager()

    var soundEnabled = true
    private(set) var musicEnabled = true

    private let engine = AVAudioEngine()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)
    private var voices: [AVAudioPlayerNode] = []
    private var nextVoice = 0
    private var isConfigured = false
    private var synthBuffers: [SoundEffect: AVAudioPCMBuffer] = [:]
    private var filePlayers: [SoundEffect: AVAudioPlayer] = [:]
    private var missingFiles: Set<SoundEffect> = []
    private var lastPlayed: [SoundEffect: TimeInterval] = [:]
    private var musicPlayer: AVAudioPlayer?
    private var currentTrack: MusicTrack?
    private var loadedTrack: MusicTrack?

    private init() {}

    // MARK: - Effects

    func play(_ effect: SoundEffect) {
        guard soundEnabled else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if let last = lastPlayed[effect], now - last < 0.04 { return }
        lastPlayed[effect] = now

        configureIfNeeded()
        if let player = filePlayer(for: effect) {
            player.currentTime = 0
            player.play()
            return
        }
        guard !voices.isEmpty, let buffer = synthBuffer(for: effect) else { return }
        if !engine.isRunning {
            do { try engine.start() } catch { return }
        }
        let voice = voices[nextVoice]
        nextVoice = (nextVoice + 1) % voices.count
        voice.stop()
        voice.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        voice.play()
    }

    // MARK: - Music

    func playMusic(_ track: MusicTrack) {
        currentTrack = track
        guard musicEnabled else { return }
        startMusic(track)
    }

    func setMusicEnabled(_ enabled: Bool) {
        musicEnabled = enabled
        if enabled {
            if let currentTrack { startMusic(currentTrack) }
        } else {
            musicPlayer?.pause()
        }
    }

    private func startMusic(_ track: MusicTrack) {
        configureIfNeeded()
        if let musicPlayer, loadedTrack == track {
            if !musicPlayer.isPlaying { musicPlayer.play() }
            return
        }
        guard let url = bundleURL(named: "music_\(track.rawValue)", extensions: ["m4a", "mp3", "caf", "wav"]),
              let player = try? AVAudioPlayer(contentsOf: url) else { return }
        musicPlayer?.stop()
        player.numberOfLoops = -1
        player.volume = 0.45
        player.play()
        musicPlayer = player
        loadedTrack = track
    }

    // MARK: - Setup

    private func configureIfNeeded() {
        guard !isConfigured else { return }
        isConfigured = true
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        guard let format else { return }
        for _ in 0..<4 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            voices.append(node)
        }
        engine.mainMixerNode.outputVolume = 0.7
        engine.prepare()
    }

    private func bundleURL(named name: String, extensions: [String]) -> URL? {
        for ext in extensions {
            if let url = Bundle.main.url(forResource: name, withExtension: ext) { return url }
        }
        return nil
    }

    private func filePlayer(for effect: SoundEffect) -> AVAudioPlayer? {
        if let player = filePlayers[effect] { return player }
        guard !missingFiles.contains(effect) else { return nil }
        guard let url = bundleURL(named: "sfx_\(effect.rawValue)", extensions: ["caf", "wav", "m4a", "mp3"]),
              let player = try? AVAudioPlayer(contentsOf: url) else {
            missingFiles.insert(effect)
            return nil
        }
        player.prepareToPlay()
        filePlayers[effect] = player
        return player
    }

    // MARK: - Placeholder synth

    private struct Note {
        let frequency: Double
        let start: Double
        let duration: Double
        let volume: Double
    }

    private func notes(for effect: SoundEffect) -> [Note] {
        switch effect {
        case .tap:
            [Note(frequency: 1046.5, start: 0, duration: 0.06, volume: 0.22)]
        case .pop:
            [Note(frequency: 659.3, start: 0, duration: 0.07, volume: 0.3),
             Note(frequency: 987.8, start: 0.04, duration: 0.1, volume: 0.25)]
        case .coin:
            [Note(frequency: 1318.5, start: 0, duration: 0.08, volume: 0.28),
             Note(frequency: 1975.5, start: 0.07, duration: 0.25, volume: 0.28)]
        case .sparkle:
            [Note(frequency: 1046.5, start: 0, duration: 0.18, volume: 0.18),
             Note(frequency: 1318.5, start: 0.06, duration: 0.18, volume: 0.18),
             Note(frequency: 1568.0, start: 0.12, duration: 0.18, volume: 0.18),
             Note(frequency: 2093.0, start: 0.18, duration: 0.3, volume: 0.16)]
        case .levelUp:
            [Note(frequency: 523.3, start: 0, duration: 0.16, volume: 0.3),
             Note(frequency: 659.3, start: 0.11, duration: 0.16, volume: 0.3),
             Note(frequency: 784.0, start: 0.22, duration: 0.16, volume: 0.3),
             Note(frequency: 1046.5, start: 0.33, duration: 0.5, volume: 0.32)]
        case .error:
            [Note(frequency: 311.1, start: 0, duration: 0.12, volume: 0.25),
             Note(frequency: 261.6, start: 0.1, duration: 0.2, volume: 0.25)]
        case .unlock:
            [Note(frequency: 784.0, start: 0, duration: 0.14, volume: 0.25),
             Note(frequency: 1046.5, start: 0.09, duration: 0.14, volume: 0.25),
             Note(frequency: 1318.5, start: 0.18, duration: 0.4, volume: 0.27)]
        case .scrub:
            [Note(frequency: 1760.0, start: 0, duration: 0.05, volume: 0.14),
             Note(frequency: 2093.0, start: 0.05, duration: 0.06, volume: 0.12)]
        case .repair:
            [Note(frequency: 392.0, start: 0, duration: 0.07, volume: 0.3),
             Note(frequency: 392.0, start: 0.13, duration: 0.07, volume: 0.3),
             Note(frequency: 1568.0, start: 0.26, duration: 0.35, volume: 0.22)]
        case .pet:
            [Note(frequency: 880.0, start: 0, duration: 0.09, volume: 0.22),
             Note(frequency: 1174.7, start: 0.08, duration: 0.1, volume: 0.22),
             Note(frequency: 1318.5, start: 0.17, duration: 0.22, volume: 0.2)]
        }
    }

    private func synthBuffer(for effect: SoundEffect) -> AVAudioPCMBuffer? {
        if let cached = synthBuffers[effect] { return cached }
        guard let format else { return nil }
        let notes = notes(for: effect)
        let sampleRate = format.sampleRate
        let totalSeconds = notes.map { $0.start + $0.duration }.max() ?? 0.1
        let frameCount = AVAudioFrameCount(totalSeconds * sampleRate) + 1
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let samples = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount
        let total = Int(frameCount)
        for index in 0..<total { samples[index] = 0 }

        for note in notes {
            let startFrame = Int(note.start * sampleRate)
            let length = Int(note.duration * sampleRate)
            for offset in 0..<length {
                let index = startFrame + offset
                guard index < total else { break }
                let t = Double(offset) / sampleRate
                let attack = min(1.0, t / 0.004)
                let decay = exp(-t * 5.0 / note.duration)
                let phase = 2.0 * Double.pi * note.frequency * t
                let tone = sin(phase) * 0.8 + sin(phase * 2.0) * 0.15 + sin(phase * 3.0) * 0.05
                samples[index] += Float(tone * attack * decay * note.volume)
            }
        }
        synthBuffers[effect] = buffer
        return buffer
    }
}
