import SpriteKit
import SwiftUI

struct RootView: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            GameView()
                .ignoresSafeArea()
            #if targetEnvironment(simulator)
            SimulatorDebugPanel()
                .padding(.bottom, 6)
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
        view.ignoresSiblingOrder = true
        view.isMultipleTouchEnabled = true
        return view
    }

    func updateUIView(_ uiView: GameSKView, context: Context) {}
}

final class GameSKView: SKView {
    private var started = false

    override func layoutSubviews() {
        super.layoutSubviews()
        GameDirector.shared.safeInsets = safeAreaInsets
        if !started, bounds.width > 0, bounds.height > 0 {
            started = true
            GameDirector.shared.start(in: self)
        }
    }
}
