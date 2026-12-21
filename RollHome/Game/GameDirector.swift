import SpriteKit

/// Moves between the home screen, the level grid and the levels.
@MainActor
final class GameDirector {
    static let shared = GameDirector()

    var safeInsets: UIEdgeInsets = .zero
    let levels = Level.loadAll()
    private weak var view: SKView?
    private(set) var index = 0
    private var restartsInARow = 0

    var currentScene: SKScene? { view?.scene }

    /// The first unlocked level without stars, or the last one unlocked.
    var nextLevelIndex: Int {
        let open = min(Progress.unlocked, levels.count)
        let fresh = (1...max(open, 1)).first { Progress.stars(for: $0) == 0 } ?? open
        return max(fresh - 1, 0)
    }

    func start(in view: SKView) {
        self.view = view
        Sound.shared.setUp()
        Sound.shared.startMusic()
        #if DEBUG
        // Testing: launch with "-level N" to open straight onto level N.
        let jump = UserDefaults.standard.integer(forKey: "level")
        if levels.indices.contains(jump - 1) {
            play(index: jump - 1)
            return
        }
        #endif
        showHome(animated: false)
    }

    func play(index i: Int, transition: SKTransition? = .push(with: .left, duration: 0.32)) {
        guard levels.indices.contains(i) else {
            showLevelSelect()
            return
        }
        if i != index { restartsInARow = 0 }
        index = i
        // The music plays a touch slow and flat on twist levels.
        Sound.shared.setUneasy(levels[i].twist != .none)
        present(BoardScene(level: levels[i], index: i), transition: transition)
    }

    func next() {
        play(index: index + 1)
    }

    func restart() {
        restartsInARow += 1
        if restartsInARow >= 5 { Badges.unlock(.neverGiveUp) }
        play(index: index, transition: .crossFade(withDuration: 0.25))
    }

    func showHome(animated: Bool = true) {
        Sound.shared.setUneasy(false)
        present(HomeScene(), transition: animated ? .push(with: .right, duration: 0.3) : nil)
    }

    func showBadges() {
        Sound.shared.setUneasy(false)
        present(BadgesScene(), transition: .push(with: .left, duration: 0.3))
    }

    func showLevelSelect(animated: Bool = true) {
        Sound.shared.setUneasy(false)
        let fromHome = view?.scene is HomeScene
        present(LevelSelectScene(), transition: animated ? .push(with: fromHome ? .left : .right, duration: 0.3) : nil)
    }

    private func present(_ scene: SKScene, transition: SKTransition?) {
        guard let view else { return }
        scene.size = view.bounds.size
        scene.scaleMode = .resizeFill
        if let transition {
            view.presentScene(scene, transition: transition)
        } else {
            view.presentScene(scene)
        }
    }
}
