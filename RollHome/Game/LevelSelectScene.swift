import SpriteKit

/// The level map: a dotted path climbing through the five chapters, one stop per level.
/// Drag to scroll; it opens on the next level to play.
final class LevelSelectScene: SKScene {
    private let map = SKNode()
    private var stops: [(center: CGPoint, index: Int)] = []
    private var backButton: SKNode?
    private var mapHeight: CGFloat = 0
    private var headerHeight: CGFloat = 0

    // Scrolling
    private var dragging = false
    private var touchMoved: CGFloat = 0
    private var lastTouch: (y: CGFloat, time: TimeInterval)?
    private var velocity: CGFloat = 0
    private var lastUpdate: TimeInterval?

    private let stopRadius: CGFloat = 29
    private let spacing: CGFloat = 92
    private let signHeight: CGFloat = 120

    override func didMove(to view: SKView) {
        backgroundColor = Palette.background
        anchorPoint = .zero
        let insets = GameDirector.shared.safeInsets
        let top = size.height - max(insets.top, 40)
        headerHeight = size.height - (top - 88)
        addChild(map)
        buildMap(bottomPad: max(insets.bottom, 16) + 30)
        buildHeader(top: top)

        // Open on the next level to play, a little below the middle of the screen.
        let current = GameDirector.shared.nextLevelIndex
        if let stop = stops.first(where: { $0.index == current }) {
            map.position.y = clampedOffset(size.height * 0.4 - stop.center.y)
        }
        map.alpha = 0
        map.run(.fadeIn(withDuration: 0.2))
    }

    // MARK: Building

    private func buildHeader(top: CGFloat) {
        let plate = SKShapeNode(rect: CGRect(x: 0, y: size.height - headerHeight, width: size.width, height: headerHeight))
        plate.fillColor = Palette.background
        plate.strokeColor = .clear
        plate.zPosition = 50
        addChild(plate)
        let lip = SKShapeNode(rect: CGRect(x: 0, y: size.height - headerHeight - 3, width: size.width, height: 3))
        lip.fillColor = Palette.starEmpty.withAlphaComponent(0.7)
        lip.strokeColor = .clear
        lip.zPosition = 50
        addChild(lip)

        let back = circleButton("chevron.left")
        back.position = CGPoint(x: 34, y: top - 22)
        back.zPosition = 51
        addChild(back)
        backButton = back
        let title = TextNode("Levels", size: 30, weight: .heavy)
        title.position = CGPoint(x: size.width / 2, y: top - 22)
        title.zPosition = 51
        addChild(title)

        let levels = GameDirector.shared.levels
        let earned = levels.indices.reduce(0) { $0 + Progress.stars(for: $1 + 1) }
        let pill = SKShapeNode(rectOf: CGSize(width: 108, height: 30), cornerRadius: 15)
        pill.fillColor = Palette.tile
        pill.strokeColor = .clear
        pill.position = CGPoint(x: size.width / 2, y: top - 64)
        pill.zPosition = 51
        addChild(pill)
        let pillStar = starNode(radius: 8, filled: true)
        pillStar.position = CGPoint(x: -32, y: 0)
        pill.addChild(pillStar)
        let count = TextNode("\(earned) / \(levels.count * 3)", size: 15, weight: .bold)
        count.position = CGPoint(x: 10, y: 0)
        pill.addChild(count)
    }

    private func buildMap(bottomPad: CGFloat) {
        let levels = GameDirector.shared.levels
        let current = GameDirector.shared.nextLevelIndex
        let amplitude = min(size.width * 0.27, 120)
        var y = bottomPad
        var previous: CGPoint?

        for chapter in Chapter.allCases {
            let range = chapter.indices.clamped(to: 0..<levels.count)
            guard !range.isEmpty else { continue }
            let bandBottom = chapter == .kitchen ? -size.height : y
            let isLast = range.upperBound >= levels.count
            let bandTop = y + signHeight + CGFloat(range.count) * spacing + (isLast ? size.height : 0)
            // Each chapter's place behind its stretch of path; the first and last run on past the ends.
            let band = chapterBackdrop(chapter, size: CGSize(width: size.width, height: bandTop - bandBottom))
            band.position = CGPoint(x: 0, y: bandBottom)
            band.zPosition = -10
            map.addChild(band)

            let open = range.lowerBound + 1 <= Progress.unlocked
            let signCenter = CGPoint(x: size.width / 2, y: y + signHeight * 0.5)
            map.addChild(chapterSign(chapter, range: range, open: open, at: signCenter))
            y += signHeight

            var points: [CGPoint] = previous.map { [$0] } ?? []
            for i in range {
                let center = CGPoint(x: size.width / 2 + sin(CGFloat(i) * 0.9 + 0.6) * amplitude, y: y + spacing * 0.5)
                points.append(center)
                y += spacing
                let number = i + 1
                let node = stopNode(number: number, chapter: chapter, unlocked: number <= Progress.unlocked, isCurrent: i == current)
                node.position = center
                node.zPosition = 5
                map.addChild(node)
                stops.append((center, i))
            }
            previous = points.last
            let trail = SKShapeNode(path: smoothPath(through: points).copy(dashingWithPhase: 0, lengths: [0.1, 14]))
            trail.strokeColor = chapter.faintInk.withAlphaComponent(0.6)
            trail.lineWidth = 7
            trail.lineCap = .round
            trail.zPosition = 1
            map.addChild(trail)
        }
        mapHeight = y + 30
    }

    private func chapterSign(_ chapter: Chapter, range: Range<Int>, open: Bool, at center: CGPoint) -> SKNode {
        let node = SKNode()
        node.position = center
        node.zPosition = 6
        let width: CGFloat = 230
        let lip = SKShapeNode(rectOf: CGSize(width: width, height: 60), cornerRadius: 30)
        lip.fillColor = chapter.blockEdge
        lip.strokeColor = .clear
        lip.position = CGPoint(x: 0, y: -4)
        node.addChild(lip)
        let plate = SKShapeNode(rectOf: CGSize(width: width, height: 60), cornerRadius: 30)
        plate.fillColor = chapter.isDark ? chapter.board : Palette.tile
        plate.strokeColor = .clear
        node.addChild(plate)
        let badge = SKShapeNode(circleOfRadius: 21)
        badge.fillColor = chapter.isDark ? chapter.block : chapter.board
        badge.strokeColor = chapter.blockEdge
        badge.lineWidth = 2
        badge.position = CGPoint(x: -width / 2 + 32, y: 0)
        node.addChild(badge)
        let icon = symbolSprite(open ? chapter.symbol : "lock.fill", size: 17, color: chapter.isDark ? chapter.ink : chapter.blockEdge)
        icon.position = badge.position
        node.addChild(icon)
        let name = TextNode(chapter.name, size: 19, weight: .heavy, color: chapter.isDark ? chapter.ink : Palette.text)
        name.horizontalAlignmentMode = .left
        name.position = CGPoint(x: -width / 2 + 63, y: 9)
        node.addChild(name)
        let stars = range.reduce(0) { $0 + Progress.stars(for: $1 + 1) }
        let detail = TextNode("Levels \(range.lowerBound + 1)–\(range.upperBound)  ·  \(stars)/\(range.count * 3) ★", size: 12, weight: .bold,
                              color: chapter.isDark ? chapter.faintInk : Palette.faintText)
        detail.horizontalAlignmentMode = .left
        detail.position = CGPoint(x: -width / 2 + 63, y: -12)
        node.addChild(detail)
        if !open { node.alpha = 0.75 }
        return node
    }

    private func stopNode(number: Int, chapter: Chapter, unlocked: Bool, isCurrent: Bool) -> SKNode {
        let node = SKNode()
        let lip = SKShapeNode(circleOfRadius: stopRadius)
        lip.fillColor = isCurrent ? UIColor(hex: 0x3E7172) : chapter.blockEdge
        lip.strokeColor = .clear
        lip.position = CGPoint(x: 0, y: -4)
        node.addChild(lip)
        let face = SKShapeNode(circleOfRadius: stopRadius)
        if isCurrent {
            face.fillColor = Palette.accent
        } else if unlocked {
            face.fillColor = chapter.isDark ? chapter.block : Palette.tile
        } else {
            face.fillColor = chapter.isDark ? chapter.side : chapter.board
        }
        face.strokeColor = .clear
        node.addChild(face)

        guard unlocked else {
            node.addChild(symbolSprite("lock.fill", size: 15, color: chapter.faintInk.withAlphaComponent(0.8)))
            return node
        }
        let color: UIColor = isCurrent || chapter.isDark ? .white : Palette.text
        node.addChild(TextNode("\(number)", size: 21, weight: .heavy, color: color))
        let stars = Progress.stars(for: number)
        if !isCurrent || stars > 0 {
            for s in 0..<3 {
                let star = starNode(radius: 7, filled: s < stars)
                if s >= stars, chapter.isDark { star.fillColor = chapter.side }
                star.position = CGPoint(x: CGFloat(s - 1) * 15, y: -stopRadius - 10 + (s == 1 ? -2 : 0))
                node.addChild(star)
            }
        }
        if isCurrent {
            let ring = SKShapeNode(circleOfRadius: stopRadius + 3)
            ring.strokeColor = Palette.accent
            ring.fillColor = .clear
            ring.lineWidth = 3
            node.insertChild(ring, at: 0)
            ring.run(.repeatForever(.sequence([
                .group([.scale(to: 1.45, duration: 1.2), .fadeOut(withDuration: 1.2)]),
                .scale(to: 1, duration: 0), .fadeIn(withDuration: 0), .wait(forDuration: 0.4),
            ])))
            node.run(.repeatForever(.sequence([.moveBy(x: 0, y: 4, duration: 0.6), .moveBy(x: 0, y: -4, duration: 0.6)])))
        }
        return node
    }

    /// A smooth curve through the stops (Catmull-Rom, drawn as Béziers).
    private func smoothPath(through points: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        guard let first = points.first else { return path }
        path.move(to: first)
        for i in 0..<max(points.count - 1, 0) {
            let p0 = points[max(i - 1, 0)], p1 = points[i], p2 = points[i + 1], p3 = points[min(i + 2, points.count - 1)]
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            path.addCurve(to: p2, control1: c1, control2: c2)
        }
        return path
    }

    // MARK: Scrolling

    private func clampedOffset(_ offset: CGFloat) -> CGFloat {
        let lowest = min(0, size.height - headerHeight - mapHeight)
        return min(max(offset, lowest), 0)
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = CGFloat(min(currentTime - (lastUpdate ?? currentTime), 1.0 / 20.0))
        lastUpdate = currentTime
        guard !dragging, abs(velocity) > 5 else { return }
        let next = clampedOffset(map.position.y + velocity * dt)
        if next == map.position.y { velocity = 0 }
        map.position.y = next
        velocity *= pow(0.05, dt)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        dragging = true
        touchMoved = 0
        lastTouch = (touch.location(in: self).y, touch.timestamp)
        velocity = 0
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let last = lastTouch else { return }
        let y = touch.location(in: self).y
        let dy = y - last.y
        touchMoved += abs(dy)
        map.position.y = clampedOffset(map.position.y + dy)
        let dt = max(touch.timestamp - last.time, 1.0 / 120.0)
        velocity = velocity * 0.3 + dy / CGFloat(dt) * 0.7
        lastTouch = (y, touch.timestamp)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        dragging = false
        defer { lastTouch = nil }
        guard let touch = touches.first else { return }
        if let last = lastTouch, touch.timestamp - last.time > 0.08 { velocity = 0 }
        guard touchMoved < 10 else { return }
        velocity = 0
        let point = touch.location(in: self)
        if let back = backButton, back.hit(point, slop: 14) {
            pressPulse(back)
            Sound.shared.play(.tap)
            GameDirector.shared.showHome()
            return
        }
        guard point.y < size.height - headerHeight else { return }
        let onMap = CGPoint(x: point.x, y: point.y - map.position.y)
        guard let stop = stops.first(where: { hypot($0.center.x - onMap.x, $0.center.y - onMap.y) < stopRadius + 12 }) else { return }
        guard stop.index + 1 <= Progress.unlocked else {
            Sound.shared.play(.knock, volume: 0.4)
            Haptics.tap(.soft)
            return
        }
        Haptics.tap(.light)
        Sound.shared.play(.tap)
        GameDirector.shared.play(index: stop.index)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        dragging = false
        lastTouch = nil
    }
}
