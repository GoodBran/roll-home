import AVFoundation

/// Music and sound effects. The sounds were made with ElevenLabs (tools/gen_audio.py).
///
/// The music plays through its own small engine so its speed can be nudged: on twist
/// levels it runs a few percent slow and flat. Nobody can say what is wrong, only
/// that something is.
@MainActor
final class Sound {
    static let shared = Sound()

    enum Effect: String, CaseIterable {
        case tap, roll, knock, plunk, win, star, squish, snore, boing, whoosh, eep, pop
    }

    var musicOn: Bool {
        get { UserDefaults.standard.object(forKey: "musicOn") as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: "musicOn")
            newValue ? startMusic() : musicNode.pause()
        }
    }

    var effectsOn: Bool {
        get { UserDefaults.standard.object(forKey: "effectsOn") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "effectsOn") }
    }

    /// A few players per effect, so quick repeats overlap instead of cutting off.
    private var players: [Effect: [AVAudioPlayer]] = [:]
    private let engine = AVAudioEngine()
    private let musicNode = AVAudioPlayerNode()
    private let varispeed = AVAudioUnitVarispeed()
    private var musicBuffer: AVAudioPCMBuffer?
    private var musicScheduled = false
    private var targetRate: Float = 1
    private var rateTask: Task<Void, Never>?

    private init() {}

    func setUp() {
        useAmbientSession()
        for effect in Effect.allCases {
            guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav") else { continue }
            players[effect] = (0..<3).compactMap { _ in
                let player = try? AVAudioPlayer(contentsOf: url)
                player?.prepareToPlay()
                return player
            }
        }

        if let url = Bundle.main.url(forResource: "music", withExtension: "m4a"),
           let file = try? AVAudioFile(forReading: url),
           let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
           (try? file.read(into: buffer)) != nil {
            musicBuffer = buffer
            engine.attach(musicNode)
            engine.attach(varispeed)
            engine.connect(musicNode, to: varispeed, format: buffer.format)
            engine.connect(varispeed, to: engine.mainMixerNode, format: buffer.format)
            musicNode.volume = 0.55
        }

        // Switching the audio session for the microphone, or a phone call, stops the engine.
        let center = NotificationCenter.default
        center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { _ in
            MainActor.assumeIsolated { Sound.shared.restartMusic() }
        }
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { note in
            let ended = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.ended.rawValue
            MainActor.assumeIsolated { if ended { Sound.shared.restartMusic() } }
        }
    }

    /// Plays alongside other apps' audio and follows the ring/silent switch, like most casual games.
    func useAmbientSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    func play(_ effect: Effect, volume: Float = 1) {
        guard effectsOn, let pool = players[effect], !pool.isEmpty else { return }
        let player = pool.first { !$0.isPlaying } ?? pool[0]
        player.volume = volume
        player.currentTime = 0
        player.play()
    }

    func startMusic() {
        guard musicOn, let buffer = musicBuffer else { return }
        if !engine.isRunning {
            do { try engine.start() } catch { return }
        }
        if !musicScheduled {
            musicNode.scheduleBuffer(buffer, at: nil, options: .loops)
            musicScheduled = true
        }
        if !musicNode.isPlaying { musicNode.play() }
    }

    private func restartMusic() {
        musicNode.stop()
        musicScheduled = false
        startMusic()
    }

    /// Normal levels play the music as written; twist levels play it slightly slow and flat.
    /// The change glides over a second or so, under the scene transition.
    func setUneasy(_ uneasy: Bool) {
        let target: Float = uneasy ? 0.955 : 1
        guard target != targetRate else { return }
        targetRate = target
        rateTask?.cancel()
        rateTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let start = self.varispeed.rate
            for step in 1...20 {
                try? await Task.sleep(nanoseconds: 60_000_000)
                if Task.isCancelled { return }
                self.varispeed.rate = start + (target - start) * Float(step) / 20
            }
        }
    }
}
