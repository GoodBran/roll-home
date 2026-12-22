import SpriteKit
import SwiftUI

struct RootView: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            GameView()
                .ignoresSafeArea()
                // A swipe that starts near the bottom edge goes to the game first, not to the home gesture.
                .defersSystemGestures(on: .bottom)
            #if DEBUG && targetEnvironment(simulator)
            if !UserDefaults.standard.bool(forKey: "hideSensors") {
                SimulatorDebugPanel()
                    .padding(.bottom, 6)
            }
            #endif
        }
        .background(Color.black)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }
}

/// Hosts the single SKView that every scene is presented in.
struct GameView: UIViewRepresentable {
    func makeUIView(context: Context) -> GameSKView {
        let view = GameSKView()
        // Children draw in the order they were added (the marble's face over its ball).
        view.ignoresSiblingOrder = false
        view.isMultipleTouchEnabled = true
        return view
    }

    func updateUIView(_ uiView: GameSKView, context: Context) {}
}

final class GameSKView: SKView {
    private var started = false

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if let screen = window?.windowScene?.screen {
            preferredFramesPerSecond = screen.maximumFramesPerSecond
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        GameDirector.shared.safeInsets = safeAreaInsets
        if !started, bounds.width > 0, bounds.height > 0 {
            started = true
            GameDirector.shared.start(in: self)
        }
    }
}
