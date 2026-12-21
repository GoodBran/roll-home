import SpriteKit

/// A plain level grid with stars, like any puzzle game.
final class LevelSelectScene: SKScene {
    private var tiles: [(node: SKNode, index: Int)] = []
    private var backButton: SKNode?

    override func didMove(to view: SKView) {
        backgroundColor = Palette.background
        anchorPoint = .zero
        addChild(backdrop(size: size))
        let insets = GameDirector.shared.safeInsets
        let top = size.height - max(insets.top, 40)
        let levels = GameDirector.shared.levels

        // Back to the home screen, a title, and the stars collected.
        let back = circleButton("chevron.left")
        back.position = CGPoint(x: 34, y: top - 22)
        addChild(back)
        backButton = back
        let title = TextNode("Levels", size: 30, weight: .heavy)
        title.position = CGPoint(x: size.width / 2, y: top - 22)
        addChild(title)
        let earned = levels.indices.reduce(0) { $0 + Progress.stars(for: $1 + 1) }
        let pill = SKShapeNode(rectOf: CGSize(width: 108, height: 30), cornerRadius: 15)
        pill.fillColor = Palette.tile
        pill.strokeColor = .clear
        pill.position = CGPoint(x: size.width / 2, y: top - 64)
        addChild(pill)
        let pillStar = starNode(radius: 8, filled: true)
        pillStar.position = CGPoint(x: -32, y: 0)
        pill.addChild(pillStar)
        let count = TextNode("\(earned) / \(levels.count * 3)", size: 15, weight: .bold)
        count.position = CGPoint(x: 10, y: 0)
        pill.addChild(count)

        // Tiles fill the width; if the grid would run off the bottom, they shrink to fit.
        let columns = levels.count > 12 ? 5 : 3
        let gap: CGFloat = levels.count > 12 ? 12 : 14
        let margin: CGFloat = 18
        let rowCount = CGFloat((levels.count + columns - 1) / columns)
        let firstRowTop = top - 100
        let byWidth = (size.width - 2 * margin - CGFloat(columns - 1) * gap) / CGFloat(columns)
        let byHeight = (firstRowTop - max(insets.bottom, 16) - 12 - (rowCount - 1) * gap) / max(rowCount, 1)
        let tileSize = floor(min(byWidth, byHeight))
        let gridWidth = CGFloat(columns) * tileSize + CGFloat(columns - 1) * gap
        let startX = (size.width - gridWidth) / 2 + tileSize / 2
        // Centre the grid in the space under the header.
        let gridHeight = rowCount * tileSize + (rowCount - 1) * gap
        let spare = max(0, firstRowTop - max(insets.bottom, 16) - 12 - gridHeight)
        let startY = firstRowTop - spare * 0.18 - tileSize / 2
        let current = GameDirector.shared.nextLevelIndex + 1

        for i in levels.indices {
            let number = i + 1
            let unlocked = number <= Progress.unlocked
            let stars = Progress.stars(for: number)
            let isCurrent = number == current
            let tile = SKNode()

            let corner = tileSize * 0.26
            let lip = SKShapeNode(rectOf: CGSize(width: tileSize, height: tileSize), cornerRadius: corner)
            lip.fillColor = isCurrent ? UIColor(hex: 0x3E7172) : UIColor(hex: 0xDCD2C3)
            lip.strokeColor = .clear
            lip.position = CGPoint(x: 0, y: -4)
            tile.addChild(lip)
            let face = SKShapeNode(rectOf: CGSize(width: tileSize, height: tileSize), cornerRadius: corner)
            face.fillColor = isCurrent ? Palette.accent : (unlocked ? Palette.tile : UIColor(hex: 0xEAE3D7))
            face.strokeColor = .clear
            tile.addChild(face)

            if unlocked {
                let label = TextNode("\(number)", size: tileSize * 0.36, weight: .heavy, color: isCurrent ? .white : Palette.text)
                label.position = CGPoint(x: 0, y: isCurrent ? 0 : tileSize * 0.1)
                tile.addChild(label)
                if !isCurrent {
                    for s in 0..<3 {
                        let star = starNode(radius: tileSize * 0.085, filled: s < stars)
                        star.position = CGPoint(x: CGFloat(s - 1) * tileSize * 0.22, y: -tileSize * 0.24 + (s == 1 ? 2 : 0))
                        tile.addChild(star)
                    }
                }
            } else {
                let lock = symbolSprite("lock.fill", size: tileSize * 0.24, color: Palette.faintText.withAlphaComponent(0.7))
                tile.addChild(lock)
            }

            let row = i / columns
            let column = i % columns
            tile.position = CGPoint(
                x: startX + CGFloat(column) * (tileSize + gap),
                y: startY - CGFloat(row) * (tileSize + gap)
            )
            addChild(tile)
            if unlocked { tiles.append((tile, i)) }

            // Tiles pop in one after another; the next level to play then bobs gently.
            tile.setScale(0.6)
            tile.alpha = 0
            let grow = SKAction.scale(to: 1, duration: 0.24)
            grow.timingMode = .easeOut
            tile.run(.sequence([.wait(forDuration: 0.018 * Double(i)), .group([.fadeIn(withDuration: 0.15), grow])])) {
                if isCurrent {
                    tile.run(.repeatForever(.sequence([
                        .moveBy(x: 0, y: 4, duration: 0.6), .moveBy(x: 0, y: -4, duration: 0.6),
                    ])))
                }
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
        if let back = backButton, back.hit(point, slop: 14) {
            pressPulse(back)
            Sound.shared.play(.tap)
            GameDirector.shared.showHome()
            return
        }
        for tile in tiles where tile.node.hit(point, slop: 0) {
            Haptics.tap(.light)
            pressPulse(tile.node)
            Sound.shared.play(.tap)
            GameDirector.shared.play(index: tile.index)
            return
        }
    }
}
