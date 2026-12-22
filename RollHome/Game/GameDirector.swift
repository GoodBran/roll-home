import SpriteKit

/// Moves between the home screen, the level grid and the levels.
@MainActor
final class GameDirector {
    static let shared = GameDirector()

    var safeInsets: UIEdgeInsets = .zero
    let levels: [Level] = {
        let levels = Level.loadAll()
        Progress.begin(levels)
        return levels
    }()
    private weak var view: SKView?
    private(set) var index = 0
    private var restartsInARow = 0

    var currentScene: SKScene? { view?.scene }

    /// After the ending, Play goes to the first missing star.
    var nextLevelIndex: Int {
        if let fresh = levels.indices.first(where: { Progress.stars(for: $0 + 1) == 0 }) { return fresh }
        return levels.indices.first { Progress.stars(for: $0 + 1) < 3 } ?? 0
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
        // Or straight onto a menu: "-screen badges", or "-screen levels -chapter 3".
        switch UserDefaults.standard.string(forKey: "screen") {
        case "levels":
            let chapter = UserDefaults.standard.integer(forKey: "chapter")
            showLevelSelect(animated: false, focus: chapter > 0 ? (chapter - 1) * Chapter.size : nil)
            return
        case "badges":
            present(BadgesScene(), transition: nil)
            return
        default: break
        }
        #endif
        showHome(animated: false)
    }

    func play(index i: Int, transition: SKTransition? = .push(with: .left, duration: 0.32)) {
        guard levels.indices.contains(i) else {
            showLevelSelect()
            return
        }
        if levels[i].trick == .missing, !Progress.foundMissing {
            showLevelSelect(focus: i)
            return
        }
        if i != index { restartsInARow = 0 }
        index = i
        // The music plays a touch slow and flat on twist levels.
        Sound.shared.setUneasy(!levels[i].isPlain)
        present(BoardScene(level: levels[i], index: i), transition: transition)
    }

    /// On to the next level, or back to the first unfinished one after a replay further along.
    func next() {
        play(index: Progress.isOpen(index + 2) ? index + 1 : nextLevelIndex)
    }

    #if DEBUG
    /// The simulator's Skip button ignores locks.
    func skip() {
        play(index: index + 1)
    }
    #endif

    func restart() {
        restartsInARow += 1
        if restartsInARow >= 5 { Badges.unlock(.neverGiveUp) }
        play(index: index, transition: .crossFade(withDuration: 0.25))
    }

    func replay() {
        restartsInARow = 0
        play(index: index, transition: .crossFade(withDuration: 0.2))
    }

    func showHome(animated: Bool = true) {
        Sound.shared.setUneasy(false)
        present(HomeScene(), transition: animated ? .push(with: .right, duration: 0.3) : nil)
    }

    func showBadges() {
        Sound.shared.setUneasy(false)
        present(BadgesScene(), transition: .push(with: .left, duration: 0.3))
    }

    func showLevelSelect(animated: Bool = true, focus: Int? = nil) {
        Sound.shared.setUneasy(false)
        let fromHome = view?.scene is HomeScene
        restartsInARow = 0
        let map = LevelSelectScene()
        map.focusIndex = focus ?? (view?.scene as? BoardScene)?.index
        present(map, transition: animated ? .push(with: fromHome ? .left : .right, duration: 0.3) : nil)
    }

    private func present(_ scene: SKScene, transition: SKTransition?) {
        guard let view else { return }
        scene.size = view.bounds.size
        scene.scaleMode = .resizeFill
        if let transition {
            view.presentScene(scene, transition: UIAccessibility.isReduceMotionEnabled ? .crossFade(withDuration: 0.15) : transition)
        } else {
            view.presentScene(scene)
        }
    }
}
