import SpriteKit

/// A finish and a chance to chase the next star without leaving the board.
final class CompleteOverlay: SKNode {
    private let nextButton: SKNode
    private let levelsButton = SKNode()
    private let retryButton = SKNode()
    private let isFinal: Bool
    private var leaving = false

    init(sceneSize: CGSize, index: Int, stars: Int, tenths: Int, moves: Int, previousBest: Int?) {
        let levels = GameDirector.shared.levels
        let level = levels[index]
        let chapter = Chapter.of(index: index)
        let next = Chapter.of(index: index + 1)
        isFinal = index == levels.count - 1
        let chapterEnd = isFinal || next != chapter
        let action = isFinal ? "Back home" : (chapterEnd ? "Next · \(next.name)" : "Next level")
        nextButton = makeButton(action, width: 244)
        super.init()

        let center = CGPoint(x: sceneSize.width / 2, y: sceneSize.height / 2)
        let dim = SKSpriteNode(color: UIColor(hex: 0x3B342E).withAlphaComponent(0.28), size: sceneSize)
        dim.anchorPoint = .zero
        addChild(dim)
        let reducedMotion = UIAccessibility.isReduceMotionEnabled
        if !reducedMotion, stars == 3 || chapterEnd { confetti(in: self, size: sceneSize) }

        // Everything on the card lives in one node, so the card can spring in as a whole.
        let card = SKNode()
        card.position = center
        card.zPosition = 10
        addChild(card)
        let cardSize = CGSize(width: min(326, sceneSize.width - 28), height: 402)
        let lip = SKShapeNode(rectOf: cardSize, cornerRadius: 34)
        lip.fillColor = UIColor(hex: 0xDCD2C3)
        lip.strokeColor = .clear
        lip.position = CGPoint(x: 0, y: -7)
        card.addChild(lip)
        let face = SKShapeNode(rectOf: cardSize, cornerRadius: 34)
        face.fillColor = Palette.tile
        face.strokeColor = .clear
        card.addChild(face)

        let caption = TextNode("\(chapter.name)  ·  Level \(index + 1)", size: 15, weight: .bold, color: Palette.faintText)
        caption.position = CGPoint(x: 0, y: 168)
        card.addChild(caption)
        let words = isFinal ? "Home at last!" : chapterEnd ? "\(chapter.name) clear!" : ["", "Made it!", "Nice!", "Perfect!"][stars]
        let title = TextNode(words, size: 34, weight: .heavy)
        title.position = CGPoint(x: 0, y: 133)
        card.addChild(title)

        for i in 0..<3 {
            let spot = CGPoint(x: CGFloat(i - 1) * 65, y: i == 1 ? 76 : 66)
            let radius: CGFloat = i == 1 ? 31 : 25
            let empty = starNode(radius: radius, filled: false)
            empty.fillColor = UIColor(hex: 0xEEE8DF)
            empty.position = spot
            card.addChild(empty)
            guard i < stars else { continue }
            let star = starNode(radius: radius, filled: true)
            star.fillColor = UIColor(hex: 0xD69226)
            let light = starNode(radius: radius, filled: true)
            light.fillColor = UIColor(hex: 0xFFC74E)
            light.position.y = 3
            star.addChild(light)
            star.position = spot
            card.addChild(star)
            if reducedMotion { continue }
            star.setScale(0)
            star.zRotation = -0.6
            let delay = 0.3 + Double(i) * 0.22
            star.run(.sequence([
                .wait(forDuration: delay),
                .run { Sound.shared.play(.star, volume: 0.6 + 0.15 * Float(i)); Haptics.tap(.light) },
                .group([.scale(to: 1.3, duration: 0.14), .rotate(toAngle: 0, duration: 0.2)]),
                .scale(to: 1, duration: 0.1),
            ]))
            // A small sparkle burst behind each star as it lands.
            card.run(.wait(forDuration: delay + 0.08)) { [weak card] in
                guard let card else { return }
                for k in 0..<6 {
                    let spark = SKShapeNode(circleOfRadius: 3)
                    spark.fillColor = Palette.star
                    spark.strokeColor = .clear
                    spark.position = spot
                    card.addChild(spark)
                    let angle = CGFloat(k) / 6 * .pi * 2
                    spark.run(.sequence([
                        .group([.moveBy(x: cos(angle) * 34, y: sin(angle) * 34, duration: 0.35), .fadeOut(withDuration: 0.35)]),
                        .removeFromParent(),
                    ]))
                }
            }
        }

        let stats = SKShapeNode(rectOf: CGSize(width: cardSize.width - 40, height: 72), cornerRadius: 19)
        stats.fillColor = UIColor(hex: 0xF8F5EF)
        stats.strokeColor = .clear
        stats.position.y = -11
        card.addChild(stats)
        let countsMoves = level.countsMoves
        let par = level.movePar
        let onPar = !countsMoves || moves <= par
        let inTime = tenths <= Int((level.goldTime * 10).rounded())
        let time = String(format: "%.1fs", Double(tenths) / 10)
        let goal = String(format: "%.1fs", level.goldTime)
        let column = countsMoves ? (cardSize.width - 40) / 4 : 0
        func metric(_ name: String, _ value: String, met: Bool, x: CGFloat) {
            let ink = met ? UIColor(hex: 0x33716B) : UIColor(hex: 0xAC4027)
            let label = TextNode(name, size: 14, weight: .bold)
            label.position = CGPoint(x: x + 10, y: 13)
            stats.addChild(label)
            let mark = symbolSprite(met ? "checkmark.circle.fill" : "minus.circle", size: 13, color: ink)
            mark.position = CGPoint(x: x - label.frame.width / 2 - 2, y: 13)
            stats.addChild(mark)
            let number = TextNode(value, size: 19, weight: .heavy, color: ink)
            number.position = CGPoint(x: x, y: -11)
            let available = countsMoves ? column * 2 - 12 : cardSize.width - 60
            if number.frame.width > available { number.setScale(available / number.frame.width) }
            stats.addChild(number)
        }
        if countsMoves {
            stats.addChild(SKSpriteNode(color: Palette.starEmpty, size: CGSize(width: 1, height: 40)))
            metric("Moves", "\(moves) / \(par)", met: onPar, x: -column)
        }
        metric("Time", "\(time) / \(goal)", met: inTime, x: column)

        let note: String
        if isFinal {
            let total = levels.indices.reduce(0) { $0 + Progress.stars(for: $1 + 1) }
            note = "\(total) of \(levels.count * 3) stars collected"
        } else if stars == 3, let best = previousBest {
            note = tenths < best ? "New personal best!" : String(format: "Best three-star time · %.1fs", Double(best) / 10)
        } else if stars == 3 {
            note = countsMoves ? "Right on target!" : "Home in record time!"
        } else if !onPar && !inTime {
            note = "Hit both targets for 3 stars"
        } else if !onPar {
            note = "For 3 stars, use \(par) \(par == 1 ? "move" : "moves")"
        } else {
            note = "For 3 stars, finish in \(goal)"
        }
        let detail = TextNode(note, size: 15, weight: .semibold, color: Palette.faintText)
        detail.position.y = -67
        card.addChild(detail)

        nextButton.position = CGPoint(x: 0, y: -115)
        card.addChild(nextButton)
        func link(_ node: SKNode, _ text: String, symbol: String, x: CGFloat) {
            let icon = symbolSprite(symbol, size: 15)
            icon.position.x = -27
            node.addChild(icon)
            let label = TextNode(text, size: 16, weight: .bold)
            label.position.x = 12
            node.addChild(label)
            node.position = CGPoint(x: x, y: -171)
            card.addChild(node)
        }
        link(retryButton, "Retry", symbol: "arrow.counterclockwise", x: -64)
        link(levelsButton, "Levels", symbol: "map.fill", x: 64)

        dim.alpha = 0
        dim.run(.fadeIn(withDuration: 0.2))
        guard !reducedMotion else { return }
        card.setScale(0.7)
        card.alpha = 0
        let pop = SKAction.scale(to: 1.04, duration: 0.18)
        pop.timingMode = .easeOut
        card.run(.group([.fadeIn(withDuration: 0.15), .sequence([pop, .scale(to: 1, duration: 0.1)])]))
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func handleTap(_ point: CGPoint) {
        guard !leaving, let card = nextButton.parent else { return }
        let local = convert(point, to: card)
        if nextButton.hit(local, slop: 5) {
            if isFinal { GameDirector.shared.showHome() } else { GameDirector.shared.next() }
        } else if retryButton.hit(local, slop: 15) {
            GameDirector.shared.replay()
        } else if levelsButton.hit(local, slop: 15) {
            GameDirector.shared.showLevelSelect()
        } else {
            return
        }
        leaving = true
        Sound.shared.play(.tap)
        Haptics.tap(.light)
    }
}
