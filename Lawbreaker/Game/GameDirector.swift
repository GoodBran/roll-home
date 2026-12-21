import SpriteKit

/// The outcome of one level. Fewer years is better.
struct CaseResult {
    let levelID: String
    let lawNumber: Int
    let lawText: String
    let elapsed: TimeInterval
    let fails: Int
    let hintsRequested: Int

    var years: Int {
        min(99, 1 + Int(elapsed / 15) + fails + hintsRequested * 2)
    }
}

/// Owns the level order and moves between levels and the Sentence screen.
@MainActor
final class GameDirector {
    static let shared = GameDirector()

    var safeInsets: UIEdgeInsets = .zero
    private weak var view: SKView?
    private(set) var index = 0

    /// Each level is one broken "law". Add new levels here.
    private let levels: [() -> LevelScene] = [
        { TapToStartLevel() },
        { FlappyGetawayLevel() },
        { PhotographKeyLevel() },
    ]

    func start(in view: SKView) {
        self.view = view
        present(levelAt: 0, animated: false)
    }

    func next() {
        present(levelAt: index + 1)
    }

    func restart() {
        present(levelAt: 0)
    }

    func showSentence(_ result: CaseResult) {
        let best = recordBest(result)
        present(SentenceScene(result: result, best: best), transition: .doorway(withDuration: 0.6))
    }

    private func present(levelAt i: Int, animated: Bool = true) {
        index = i
        let scene: SKScene
        if i < levels.count {
            let level = levels[i]()
            level.lawNumber = i + 1
            scene = level
        } else {
            scene = EndScene()
        }
        present(scene, transition: animated ? .push(with: .left, duration: 0.45) : nil)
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

    /// Saves the shortest sentence for the level and returns it.
    private func recordBest(_ result: CaseResult) -> Int {
        let key = "best.\(result.levelID)"
        let defaults = UserDefaults.standard
        let previous = defaults.integer(forKey: key)
        if previous == 0 || result.years < previous {
            defaults.set(result.years, forKey: key)
            return result.years
        }
        return previous
    }
}
