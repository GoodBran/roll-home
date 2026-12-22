#if DEBUG && targetEnvironment(simulator)
import SwiftUI

/// The simulator has no tilt, shake or proximity sensor, so this strip stands in
/// for the phone's hardware. It is compiled out of device builds.
struct SimulatorDebugPanel: View {
    @State private var tiltX: Double = 0
    @State private var tiltY: Double = -0.7
    @State private var blowing = false
    @State private var covered = false
    @State private var faceDown = false
    @State private var open = false

    var body: some View {
        if open {
            controls
        } else {
            HStack {
                Button("Sensors") { open = true }
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Color.black.opacity(0.45), in: Capsule())
                Spacer()
            }
            .padding(.horizontal, 12)
        }
    }

    private var controls: some View {
        VStack(spacing: 4) {
            HStack {
                Text("Tilt x").frame(width: 52, alignment: .leading)
                Slider(value: $tiltX, in: -1...1)
            }
            HStack {
                Text("Tilt y").frame(width: 52, alignment: .leading)
                Slider(value: $tiltY, in: -1...1)
            }
            HStack(spacing: 8) {
                Text(blowing ? "Blowing…" : "Hold to blow")
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(blowing ? Color.orange : Color.white.opacity(0.2), in: Capsule())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in
                                blowing = true
                                InputHub.shared.simulatedMic = 0.9
                            }
                            .onEnded { _ in
                                blowing = false
                                InputHub.shared.simulatedMic = 0
                            }
                    )
                Button("Shake") { InputHub.shared.simulateShake() }
                Button(covered ? "Uncover" : "Cover") {
                    covered.toggle()
                    InputHub.shared.simulateProximity(covered)
                }
                Button("Skip") { GameDirector.shared.skip() }
            }
            HStack(spacing: 12) {
                Button("Screenshot") { InputHub.shared.simulateScreenshot() }
                Button(faceDown ? "Face up" : "Face down") {
                    faceDown.toggle()
                    InputHub.shared.simulatedFaceDown = faceDown
                }
                Button("Charger") { InputHub.shared.simulateCharger() }
                Button("Upside") { tiltY = tiltY > 0 ? -0.7 : 0.9 }
                Button("Sideways") { tiltX = abs(tiltX) > 0.5 ? 0 : -1 }
                Button("Hide") { open = false }
            }
        }
        .font(.caption.bold())
        .foregroundStyle(.white)
        .padding(8)
        .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 8)
        .onChange(of: tiltX) { _, value in InputHub.shared.simulatedGravity.dx = value }
        .onChange(of: tiltY) { _, value in InputHub.shared.simulatedGravity.dy = value }
    }
}
#endif
