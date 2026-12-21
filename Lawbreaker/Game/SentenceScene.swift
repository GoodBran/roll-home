import SpriteKit

/// Shown after each level: your "sentence" in years instead of stars. Fewer is better.
final class SentenceScene: SKScene {
    private let result: CaseResult
    private let best: Int
    private var canContinue = false

    init(result: CaseResult, best: Int) {
        self.result = result
        self.best = best
        super.init(size: .zero)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func didMove(to view: SKView) {
        backgroundColor = Theme.paper
        anchorPoint = .zero
        let x = size.width / 2
        let mid = size.height / 2
        let width = min(size.width - 48, 340)

        let header = makeLabel("CASE CLOSED", size: 40, color: Theme.red)
        header.position = CGPoint(x: x, y: mid + 190)
        header.zRotation = -0.06
        addChild(header)

        let law = makeLabel("Law #\(result.lawNumber) broken: \"\(result.lawText)\"", size: 17, color: Theme.fadedInk, font: Theme.medium, width: width)
        law.position = CGPoint(x: x, y: mid + 118)
        addChild(law)

        let caption = makeLabel("SENTENCE", size: 18, color: Theme.ink, font: Theme.bold)
        caption.position = CGPoint(x: x, y: mid + 50)
        addChild(caption)

        let years = makeLabel(result.years == 1 ? "1 year" : "\(result.years) years", size: 64, color: Theme.ink)
        years.position = CGPoint(x: x, y: mid - 8)
        addChild(years)

        let seconds = Int(result.elapsed.rounded())
        let time = String(format: "%d:%02d", seconds / 60, seconds % 60)
        let details = "Time \(time)   ·   Busted \(result.fails)×   ·   Lawyer \(result.hintsRequested)×"
        let detailLabel = makeLabel(details, size: 15, color: Theme.fadedInk, font: Theme.medium, width: width)
        detailLabel.position = CGPoint(x: x, y: mid - 70)
        addChild(detailLabel)

        let bestText = result.years <= best ? "New personal best" : "Personal best: \(best) years"
        let bestLabel = makeLabel(bestText, size: 16, color: Theme.green, font: Theme.bold)
        bestLabel.position = CGPoint(x: x, y: mid - 104)
        addChild(bestLabel)

        let next = makeLabel("tap for your next crime", size: 18, color: Theme.ink, font: Theme.bold)
        next.position = CGPoint(x: x, y: mid - 200)
        next.alpha = 0
        addChild(next)
        next.run(.sequence([
            .wait(forDuration: 0.8),
            .run { [weak self] in self?.canContinue = true },
            .repeatForever(.sequence([.fadeIn(withDuration: 0.5), .fadeAlpha(to: 0.35, duration: 0.5)])),
        ]))
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard canContinue else { return }
        canContinue = false
        GameDirector.shared.next()
    }
}

/// Shown after the last level that exists so far.
final class EndScene: SKScene {
    override func didMove(to view: SKView) {
        backgroundColor = Theme.ink
        anchorPoint = .zero
        let width = min(size.width - 48, 340)
        let lines: [(String, CGFloat, UIColor, String, CGFloat)] = [
            ("WANTED", 56, Theme.mustard, Theme.heavy, 120),
            ("You've broken every law we've written so far.", 22, Theme.paper, Theme.bold, 20),
            ("More crimes coming soon.", 18, Theme.paper.withAlphaComponent(0.7), Theme.medium, -50),
            ("tap to start over", 16, Theme.paper.withAlphaComponent(0.7), Theme.bold, -180),
        ]
        for (text, fontSize, color, font, offset) in lines {
            let label = makeLabel(text, size: fontSize, color: color, font: font, width: width)
            label.position = CGPoint(x: size.width / 2, y: size.height / 2 + offset)
            addChild(label)
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        GameDirector.shared.restart()
    }
}
