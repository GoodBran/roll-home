import SpriteKit

/// Under the level title: the moves so far against par, and the stars still on offer, with a
/// bar that drains until the next star is lost. Calmer than a ticking clock, and it says what
/// the time is for.
final class StarClock: SKNode {
    private let level: Level
    private let movesText: TextNode?
    private let ink: UIColor
    private let overPar: UIColor
    private let empty: UIColor
    private var stars: [SKShapeNode] = []
    private let fill = SKSpriteNode(color: Palette.star, size: CGSize(width: 1, height: 1))
    private var shownStars = 3
    private var shownMoves = -1
    private var silverStart: TimeInterval = 0

    private let starRadius: CGFloat = 6.5
    private let barWidth: CGFloat = 50
    private let barHeight: CGFloat = 6

    init(level: Level, ink: UIColor, dark: Bool) {
        self.level = level
        self.ink = ink
        overPar = dark ? UIColor(hex: 0xFFAA8E) : UIColor(hex: 0xAC4027)
        empty = dark ? UIColor.white.withAlphaComponent(0.25) : UIColor(hex: 0xC9BFAF)
        movesText = level.countsMoves ? TextNode("", size: 14, weight: .semibold, color: ink) : nil
        super.init()

        let gauge = SKNode()
        let starsWidth = starRadius * 2 * 3 + 6
        let gaugeWidth = starsWidth + 8 + barWidth
        for i in 0..<3 {
            let star = starNode(radius: starRadius, filled: true)
            star.position = CGPoint(x: starRadius + CGFloat(i) * (starRadius * 2 + 3), y: 0)
            gauge.addChild(star)
            stars.append(star)
        }
        let barX = starsWidth + 8
        let track = SKShapeNode(rect: CGRect(x: barX, y: -barHeight / 2, width: barWidth, height: barHeight), cornerRadius: barHeight / 2)
        track.fillColor = dark ? UIColor.white.withAlphaComponent(0.16) : Palette.starEmpty.withAlphaComponent(0.7)
        track.strokeColor = .clear
        gauge.addChild(track)
        let crop = SKCropNode()
        let mask = SKShapeNode(rect: CGRect(x: barX, y: -barHeight / 2, width: barWidth, height: barHeight), cornerRadius: barHeight / 2)
        mask.fillColor = .white
        crop.maskNode = mask
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: barX, y: 0)
        fill.size = CGSize(width: barWidth, height: barHeight)
        crop.addChild(fill)
        gauge.addChild(crop)
        addChild(gauge)

        if let movesText {
            // "Moves 2/3  ·  ★★★ ▬▬▬", centred as a whole.
            movesText.string = "Moves 0/\(level.movePar)"
            movesText.horizontalAlignmentMode = .right
            let dot = TextNode("·", size: 14, weight: .heavy, color: ink.withAlphaComponent(0.6))
            addChild(movesText)
            addChild(dot)
            let textWidth: CGFloat = 78
            let total = textWidth + 18 + gaugeWidth
            movesText.position = CGPoint(x: -total / 2 + textWidth, y: 0)
            dot.position = CGPoint(x: -total / 2 + textWidth + 9, y: 0)
            gauge.position = CGPoint(x: -total / 2 + textWidth + 18, y: 0)
        } else {
            gauge.position = CGPoint(x: -gaugeWidth / 2, y: 0)
        }
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func update(moves: Int, seconds: TimeInterval) {
        if let movesText, moves != shownMoves {
            shownMoves = moves
            movesText.string = "Moves \(moves)/\(level.movePar)"
            movesText.textColor = moves > level.movePar ? overPar : ink
            if moves > 0 {
                movesText.run(.sequence([.scale(to: 1.09, duration: 0.06), .scale(to: 1, duration: 0.12)]), withKey: "count")
            }
        }

        let earned = level.stars(moves: moves, seconds: seconds)
        if earned < shownStars {
            for i in earned..<shownStars { loseStar(stars[i]) }
            // Going over par can start the silver phase before the gold deadline.
            // Keep that same scale as the old deadline passes.
            if earned == 2 { silverStart = min(seconds, level.goldTime) }
        }
        shownStars = earned

        // Time left until the clock takes the next star.
        let fraction: Double
        switch earned {
        case 3: fraction = 1 - seconds / level.goldTime
        case 2: fraction = (level.silverTime - seconds) / (level.silverTime - silverStart)
        default: fraction = 0
        }
        fill.xScale = CGFloat(max(0, min(1, fraction)))
    }

    private func loseStar(_ star: SKShapeNode) {
        star.run(.sequence([
            .scale(to: 1.35, duration: 0.08),
            .run { [weak star, empty] in star?.fillColor = empty },
            .group([.scale(to: 1, duration: 0.18), .rotate(byAngle: -.pi / 5, duration: 0.18)]),
            .rotate(toAngle: 0, duration: 0.12),
        ]))
    }
}
