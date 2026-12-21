#if targetEnvironment(simulator)
import SwiftUI

/// The simulator has no tilt sensor and can't fire a real screenshot event,
/// so this strip stands in for the phone's hardware. It is compiled out of device builds.
struct SimulatorDebugPanel: View {
    @State private var tiltX: Double = 0
    @State private var tiltY: Double = -0.7
    @State private var blowing = false

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text("Tilt ↔").frame(width: 52, alignment: .leading)
                Slider(value: $tiltX, in: -1...1)
            }
            HStack {
                Text("Tilt ↕").frame(width: 52, alignment: .leading)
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
                Button("Screenshot") { InputHub.shared.simulateScreenshot() }
                Button("Skip") { GameDirector.shared.next() }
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
