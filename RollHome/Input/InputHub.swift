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

    private let engine = AVAudioEngine()
    private let meter = MicMeter()
    private(set) var micRunning = false

    /// 0 (silence) to 1 (blowing straight into the mic).
    var micLevel: CGFloat {
        #if targetEnvironment(simulator)
        if simulatedMic > 0 { return simulatedMic }
        #endif
        return CGFloat(meter.read())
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
                completion(hub.beginListening())
            }
        }
    }

    func stopMic(for owner: AnyObject) {
        micOwners.remove(ObjectIdentifier(owner))
        guard micOwners.isEmpty, micRunning else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        micRunning = false
        meter.reset()
        // Back to the game's usual session, so the music keeps playing.
        Sound.shared.useAmbientSession()
    }

    private func beginListening() -> Bool {
        if micRunning { return true }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .mixWithOthers])
            try session.setActive(true)
        } catch {
            return false
        }
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else { return false }
        input.installTap(onBus: 0, bufferSize: 1024, format: format, block: Self.makeTap(meter))
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            return false
        }
        micRunning = true
        return true
    }

    // Built outside the main actor: these closures run on audio and permission threads.
    nonisolated private static func makeTap(_ meter: MicMeter) -> AVAudioNodeTapBlock {
        { buffer, _ in meter.ingest(buffer) }
    }

    nonisolated private static func requestRecordPermission(_ done: @escaping @Sendable (Bool) -> Void) {
        AVAudioApplication.requestRecordPermission { granted in done(granted) }
    }

    // MARK: Screenshots

    /// Set by a level that wants to know when the player takes a real screenshot.
    var onScreenshot: (() -> Void)?

    func simulateScreenshot() {
        onScreenshot?()
    }

    // MARK: Simulator stand-ins

    #if targetEnvironment(simulator)
    var simulatedGravity = CGVector(dx: 0, dy: -0.7)
    var simulatedMic: CGFloat = 0
    var simulatedFaceDown = false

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
        center.addObserver(forName: UIApplication.userDidTakeScreenshotNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { InputHub.shared.onScreenshot?() }
        }
        center.addObserver(forName: UIDevice.proximityStateDidChangeNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { InputHub.shared.onProximity?(UIDevice.current.proximityState) }
        }
    }
}

/// Loudness of the mic input, written on the audio thread and read on the main thread.
final class MicMeter: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Float = 0

    func read() -> Float {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func reset() {
        lock.lock()
        value = 0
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
        // A quiet room sits around -55 dB, blowing straight into the mic near -10 dB.
        let normalized = min(max((decibels + 55) / 45, 0), 1)
        lock.lock()
        // Rise fast, fall slowly, so a breath feels steady instead of flickering.
        let rate: Float = normalized > value ? 0.6 : 0.15
        value += (normalized - value) * rate
        lock.unlock()
    }
}

@MainActor
enum Haptics {
    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}
