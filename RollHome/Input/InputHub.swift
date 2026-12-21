import AVFoundation
import CoreMotion
import UIKit

/// One place that turns the phone's hardware into simple values levels can poll each frame:
/// tilt (gravity), shaking, how hard you are blowing into the mic, the proximity sensor,
/// and screenshot events.
/// In the simulator, `SimulatorDebugPanel` drives the `simulated…` values instead.
@MainActor
final class InputHub {
    static let shared = InputHub()

    // MARK: Tilt

    private let motion = CMMotionManager()

    /// Gravity in screen terms: x points right, y points to the top of the phone.
    /// Holding the phone upright gives roughly (0, -1); lying flat gives (0, 0).
    var gravity: CGVector {
        #if targetEnvironment(simulator)
        return simulatedGravity
        #else
        guard let g = motion.deviceMotion?.gravity else { return CGVector(dx: 0, dy: -1) }
        return CGVector(dx: g.x, dy: g.y)
        #endif
    }

    /// True while the phone lies screen-down (needs `startMotion(for:)`).
    var isFaceDown: Bool {
        #if targetEnvironment(simulator)
        return simulatedFaceDown
        #else
        guard let g = motion.deviceMotion?.gravity else { return false }
        return g.z > 0.8
        #endif
    }

    /// True while the phone is held with its top pointing down (needs `startMotion(for:)`).
    var isUpsideDown: Bool {
        gravity.dy > 0.45
    }

    // Each sensor is shared, so every start and stop names its owner (a scene). A sensor
    // only switches off when its last owner lets go. During a scene transition the new
    // scene starts before the old one stops, and the old one must not switch off the
    // sensor the new one just started.
    private var motionOwners = Set<ObjectIdentifier>()
    private var micOwners = Set<ObjectIdentifier>()
    private var proximityOwner: ObjectIdentifier?

    func startMotion(for owner: AnyObject) {
        motionOwners.insert(ObjectIdentifier(owner))
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 60.0
        motion.startDeviceMotionUpdates()
    }

    func stopMotion(for owner: AnyObject) {
        motionOwners.remove(ObjectIdentifier(owner))
        if motionOwners.isEmpty { motion.stopDeviceMotionUpdates() }
    }

    /// True while the phone is being shaken hard (needs `startMotion(for:)`).
    var isShaking: Bool {
        #if targetEnvironment(simulator)
        return Date() < simulatedShakeUntil
        #else
        guard let a = motion.deviceMotion?.userAcceleration else { return false }
        return (a.x * a.x + a.y * a.y + a.z * a.z).squareRoot() > 1.3
        #endif
    }

    // MARK: Proximity sensor

    /// Called when something covers the top of the phone (true) or uncovers it (false).
    /// While monitoring is on, iOS turns the screen off when it is covered, as during a call.
    private(set) var onProximity: ((Bool) -> Void)?

    func startProximity(for owner: AnyObject, onChange: @escaping (Bool) -> Void) {
        proximityOwner = ObjectIdentifier(owner)
        onProximity = onChange
        UIDevice.current.isProximityMonitoringEnabled = true
    }

    func stopProximity(for owner: AnyObject) {
        guard proximityOwner == ObjectIdentifier(owner) else { return }
        proximityOwner = nil
        onProximity = nil
        UIDevice.current.isProximityMonitoringEnabled = false
    }

    // MARK: Microphone

    private let mic = MicEngine()
    private(set) var micRunning = false

    /// 0 (silence) to 1 (blowing straight into the mic).
    var micLevel: CGFloat {
        #if targetEnvironment(simulator)
        if simulatedMic > 0 { return simulatedMic }
        #endif
        return CGFloat(mic.meter.read())
    }

    /// Asks for mic permission if needed, then starts listening. Calls back with whether it is listening.
    func startMic(for owner: AnyObject, _ completion: @escaping @MainActor (Bool) -> Void) {
        let id = ObjectIdentifier(owner)
        micOwners.insert(id)
        Self.requestRecordPermission { granted in
            Task { @MainActor in
                let hub = InputHub.shared
                // The level may have been left while the permission prompt was up.
                guard hub.micOwners.contains(id) else { return }
                guard granted else { completion(false); return }
                hub.mic.start { listening in
                    Task { @MainActor in
                        let hub = InputHub.shared
                        guard hub.micOwners.contains(id) else {
                            // Left while it was starting up.
                            if hub.micOwners.isEmpty { hub.mic.stop() }
                            return
                        }
                        hub.micRunning = listening
                        completion(listening)
                    }
                }
            }
        }
    }

    func stopMic(for owner: AnyObject) {
        guard micOwners.remove(ObjectIdentifier(owner)) != nil, micOwners.isEmpty else { return }
        micRunning = false
        mic.stop()
    }

    nonisolated private static func requestRecordPermission(_ done: @escaping @Sendable (Bool) -> Void) {
        AVAudioApplication.requestRecordPermission { granted in done(granted) }
    }

    // MARK: Battery

    private var batteryOwner: ObjectIdentifier?

    func startBattery(for owner: AnyObject) {
        batteryOwner = ObjectIdentifier(owner)
        UIDevice.current.isBatteryMonitoringEnabled = true
    }

    func stopBattery(for owner: AnyObject) {
        guard batteryOwner == ObjectIdentifier(owner) else { return }
        batteryOwner = nil
        UIDevice.current.isBatteryMonitoringEnabled = false
    }

    // MARK: Simulator stand-ins

    #if targetEnvironment(simulator)
    var simulatedGravity = CGVector(dx: 0, dy: -0.7)
    var simulatedMic: CGFloat = 0
    var simulatedFaceDown = false

    func simulateScreenshot() {
        NotificationCenter.default.post(name: UIApplication.userDidTakeScreenshotNotification, object: nil)
    }

    /// Pretends a charger was plugged in or pulled out.
    func simulateCharger() {
        NotificationCenter.default.post(name: UIDevice.batteryStateDidChangeNotification, object: UIDevice.current)
    }
    private var simulatedShakeUntil = Date.distantPast

    func simulateShake() {
        simulatedShakeUntil = Date().addingTimeInterval(0.3)
    }

    func simulateProximity(_ near: Bool) {
        onProximity?(near)
    }
    #endif

    private init() {
        let center = NotificationCenter.default
        center.addObserver(forName: UIDevice.proximityStateDidChangeNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { InputHub.shared.onProximity?(UIDevice.current.proximityState) }
        }
    }
}

/// The mic, started and stopped on its own queue in the order asked. Switching the audio
/// session can take a moment on a phone (and can hang outright in the simulator); the game
/// must keep drawing meanwhile.
final class MicEngine: @unchecked Sendable {
    let meter = MicMeter()
    private let queue = DispatchQueue(label: "rollhome.mic")
    private let engine = AVAudioEngine()
    // Only touched on `queue`.
    private var running = false

    func start(_ done: @escaping @Sendable (Bool) -> Void) {
        queue.async { done(self.startNow()) }
    }

    func stop() {
        queue.async { self.stopNow() }
    }

    private func startNow() -> Bool {
        if running { return true }
        let session = AVAudioSession.sharedInstance()
        // A missing input or failed engine start can leave playback on the
        // recording session even though the level is using its touch fallback.
        defer { if !running { restorePlayback() } }
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .mixWithOthers])
            try session.setActive(true)
        } catch {
            return false
        }
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else { return false }
        let meter = meter
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in meter.ingest(buffer) }
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            return false
        }
        running = true
        return true
    }

    private func stopNow() {
        guard running else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        running = false
        meter.reset()
        restorePlayback()
    }

    private func restorePlayback() {
        // Back to the game's usual session, so the music keeps playing.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)
    }
}

/// Loudness of the mic input, written on the audio thread and read on the main thread.
final class MicMeter: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Float = 0
    /// The room's own sound in dB: a fan, talking, the game's music through the speaker.
    /// It follows quiet and steady sound, but not a breath, which sits far above it.
    private var floor: Float = -50

    func read() -> Float {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func reset() {
        lock.lock()
        value = 0
        floor = -50
        lock.unlock()
    }

    func ingest(_ buffer: AVAudioPCMBuffer) {
        guard let samples = buffer.floatChannelData?[0] else { return }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return }
        var sum: Float = 0
        for i in 0..<count { sum += samples[i] * samples[i] }
        let rms = (sum / Float(count)).squareRoot()
        let decibels = 20 * log10(max(rms, 1e-7))
        lock.lock()
        // A quiet room sits around -55 dB, blowing straight into the mic near -10 dB. Only
        // sound well above the room's own level counts, so music or chatter never blows.
        if decibels < floor {
            floor += (decibels - floor) * 0.3
        } else if decibels < -22 {
            floor += (decibels - floor) * 0.02
        }
        let normalized = min(max((decibels - max(floor + 10, -45)) / 30, 0), 1)
        // Rise fast, fall slowly, so a breath feels steady instead of flickering.
        let rate: Float = normalized > value ? 0.6 : 0.15
        value += (normalized - value) * rate
        lock.unlock()
    }
}

@MainActor
enum Haptics {
    static var enabled: Bool {
        get { UserDefaults.standard.object(forKey: "hapticsOn") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "hapticsOn") }
    }

    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    static func success() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func error() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}
