import SpriteKit

/// The badge room: a scrolling wall of medals. Tap one to read what it was for,
/// or, while locked, a teaser that doubles as a hint.
final class BadgesScene: SKScene {
    private let content = SKNode()
    private var medals: [(node: SKNode, badge: Badge)] = []
    private var skinNodes: [(node: SKNode, skin: MarbleSkin)] = []
    private var themeNodes: [(node: SKNode, theme: BoardTheme)] = []
    private var skinRing: SKShapeNode?
    private var themeRing: SKShapeNode?
    private let skinName = TextNode(MarbleSkin.current.name, size: 15, weight: .bold, color: Palette.faintText)
    private let themeName = TextNode(BoardTheme.current.name, size: 15, weight: .bold, color: Palette.faintText)
    private var backButton: SKNode?
    private var detail: SKNode?
    private var contentTop: CGFloat = 0
    private var contentHeight: CGFloat = 0
    private var viewTop: CGFloat = 0
    private var dragStart: CGPoint?
    private var dragOrigin: CGFloat = 0
    private var dragged = false
    private var lastDrag: (y: CGFloat, time: TimeInterval)?
    private var velocity: CGFloat = 0

    override func didMove(to view: SKView) {
        backgroundColor = Palette.background
        anchorPoint = .zero
        addChild(backdrop(size: size))
        Badges.unlock(.curious)
        let insets = GameDirector.shared.safeInsets
        let top = size.height - max(insets.top, 40)

        // A header strip that the medals scroll under.
        let header = SKSpriteNode(color: UIColor(hex: 0xF8F4ED), size: CGSize(width: size.width, height: size.height - (top - 96)))
        header.anchorPoint = .zero
        header.position = CGPoint(x: 0, y: top - 96)
        header.zPosition = 50
        addChild(header)
        let back = circleButton("chevron.left")
        back.position = CGPoint(x: 34, y: top - 22)
        back.zPosition = 51
        addChild(back)
        backButton = back
        let title = TextNode("Badges", size: 30, weight: .heavy)
        title.position = CGPoint(x: size.width / 2, y: top - 22)
        title.zPosition = 51
        addChild(title)
        let count = TextNode("\(Badges.count) of \(Badge.allCases.count) collected", size: 15, weight: .bold, color: Palette.faintText)
        count.position = CGPoint(x: size.width / 2, y: top - 62)
        count.zPosition = 51
        addChild(count)

        viewTop = top - 96
        addChild(content)
        let styleHeight = buildStyle()
        let columns = 3
        let cellWidth = (size.width - 24) / CGFloat(columns)
        let cellHeight: CGFloat = 138
        let radius: CGFloat = 36
        for (i, badge) in Badge.allCases.enumerated() {
            let unlocked = Badges.has(badge)
            let cellNode = SKNode()
            let row = i / columns
            let column = i % columns
            cellNode.position = CGPoint(x: 12 + cellWidth * (CGFloat(column) + 0.5), y: -CGFloat(row) * cellHeight - 64 - styleHeight)
            let medal = medalNode(badge, radius: radius, unlocked: unlocked)
            cellNode.addChild(medal)
            let name = TextNode(unlocked ? badge.title : "???", size: 13, weight: .bold, color: unlocked ? Palette.text : Palette.faintText)
            name.position = CGPoint(x: 0, y: -radius - 18)
            if unlocked, name.frame.width > cellWidth - 8 { name.setScale((cellWidth - 8) / name.frame.width) }
            cellNode.addChild(name)
            content.addChild(cellNode)
            medals.append((cellNode, badge))
            guard !UIAccessibility.isReduceMotionEnabled else { continue }
            cellNode.setScale(0.5)
            cellNode.alpha = 0
            let pop = SKAction.group([.scale(to: 1, duration: 0.25), .fadeIn(withDuration: 0.15)])
            pop.timingMode = .easeOut
            cellNode.run(.sequence([.wait(forDuration: 0.02 * Double(i)), pop]))
            if unlocked {
                // Earned medals catch the light now and then.
                medal.run(.repeatForever(.sequence([
                    .wait(forDuration: 3 + Double(i % 5) * 0.7),
                    .scale(to: 1.08, duration: 0.15), .scale(to: 1, duration: 0.2),
                ])))
            }
        }
        let rows = CGFloat((Badge.allCases.count + columns - 1) / columns)
        contentHeight = rows * cellHeight + 40 + styleHeight
        contentTop = viewTop
        content.position = CGPoint(x: 0, y: contentTop)
    }

    // MARK: Scrolling

    private var scrollRange: ClosedRange<CGFloat> {
        let visible = viewTop - max(GameDirector.shared.safeInsets.bottom, 16)
        return contentTop...(contentTop + max(0, contentHeight - visible))
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let point = touch.location(in: self)
        dragStart = point
        dragOrigin = content.position.y
        dragged = point.y < viewTop && content.action(forKey: "settle") != nil
        lastDrag = (point.y, touch.timestamp)
        velocity = 0
        content.removeAction(forKey: "settle")
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard detail == nil, let start = dragStart, start.y < viewTop, let touch = touches.first else { return }
        let point = touch.location(in: self)
        let dy = point.y - start.y
        if abs(dy) > 8 { dragged = true }
        guard dragged else { return }
        if let last = lastDrag {
            let dt = max(touch.timestamp - last.time, 1.0 / 120.0)
            velocity = velocity * 0.3 + (point.y - last.y) / CGFloat(dt) * 0.7
        }
        lastDrag = (point.y, touch.timestamp)
        var y = dragOrigin + dy
        // Rubber-band past the ends.
        if y < scrollRange.lowerBound { y = scrollRange.lowerBound - (scrollRange.lowerBound - y) * 0.35 }
        if y > scrollRange.upperBound { y = scrollRange.upperBound + (y - scrollRange.upperBound) * 0.35 }
        content.position.y = y
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer { dragStart = nil; lastDrag = nil }
        guard let touch = touches.first, let start = dragStart else { return }
        if dragged {
            let fling = touch.timestamp - (lastDrag?.time ?? 0) < 0.08 && !UIAccessibility.isReduceMotionEnabled
            settleScroll(velocity: fling ? velocity : 0)
            return
        }
        let point = touch.location(in: self)
        guard start.distance(to: point) < 16 else { return }

        if let detail {
            detail.run(.sequence([.fadeOut(withDuration: 0.15), .removeFromParent()]))
            self.detail = nil
            return
        }
        if let back = backButton, back.hit(point, slop: 14) {
            pressPulse(back)
            Sound.shared.play(.tap)
            GameDirector.shared.showHome()
            return
        }
        guard point.y < viewTop else { return }
        let local = convert(point, to: content)
        // A rolling skin has a sheet of markings much wider than its circular mask.
        // Hit the visible column, so a neighbour's hidden artwork can't steal the tap.
        func hitOption(_ node: SKNode, count: Int) -> Bool {
            let halfWidth = (size.width - 48) / CGFloat(count) / 2
            return abs(local.x - node.position.x) <= halfWidth && (-52...32).contains(local.y - node.position.y)
        }
        for item in skinNodes where hitOption(item.node, count: skinNodes.count) {
            pressPulse(item.node)
            if item.skin.unlocked {
                Sound.shared.play(.pop, volume: 0.6)
                MarbleSkin.current = item.skin
                skinName.string = item.skin.name
                moveRing(skinRing, to: item.node)
            } else {
                Sound.shared.play(.knock, volume: 0.4)
                showCard(MarbleNode(radius: 46, skin: item.skin), title: item.skin.name,
                         text: "Collect \(item.skin.badgesNeeded) badges to unlock this marble. You have \(Badges.count).", locked: true)
            }
            return
        }
        for item in themeNodes where hitOption(item.node, count: themeNodes.count) {
            pressPulse(item.node)
            if item.theme.unlocked {
                Sound.shared.play(.pop, volume: 0.6)
                BoardTheme.current = item.theme
                themeName.string = item.theme.name
                moveRing(themeRing, to: item.node)
            } else {
                Sound.shared.play(.knock, volume: 0.4)
                showCard(themeSwatch(item.theme, size: 92), title: item.theme.name,
                         text: "Collect \(item.theme.badgesNeeded) badges to unlock this board. You have \(Badges.count).", locked: true)
            }
            return
        }
        for medal in medals where medal.node.hit(local, slop: 6) {
            pressPulse(medal.node)
            Sound.shared.play(.pop, volume: 0.5)
            showDetail(medal.badge)
            return
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        dragStart = nil
        lastDrag = nil
        settleScroll(velocity: 0)
    }

    private func settleScroll(velocity: CGFloat) {
        let range = scrollRange
        let y = content.position.y
        let glide = range.contains(y) ? max(-550, min(550, velocity * 0.2)) : 0
        let target = min(max(y + glide, range.lowerBound), range.upperBound)
        guard abs(target - y) > 0.5 else { return }
        let settle = SKAction.moveTo(y: target, duration: min(0.48, 0.15 + Double(abs(target - y)) / 1200))
        settle.timingMode = .easeOut
        content.run(settle, withKey: "settle")
    }

    // MARK: Style

    /// Marbles and boards to choose from, above the badges. Returns the height it takes.
    private func buildStyle() -> CGFloat {
        func heading(_ text: String, y: CGFloat) {
            let label = TextNode(text, size: 17, weight: .heavy)
            label.horizontalAlignmentMode = .left
            label.position = CGPoint(x: 24, y: y)
            content.addChild(label)
        }
        func lockBadge(_ needed: Int, under node: SKNode, offset: CGFloat) {
            let lock = symbolSprite("lock.fill", size: 11, color: Palette.faintText)
            lock.position = CGPoint(x: -9, y: -offset)
            node.addChild(lock)
            let count = TextNode("\(needed)", size: 12, weight: .heavy, color: Palette.faintText)
            count.position = CGPoint(x: 6, y: -offset)
            node.addChild(count)
        }
        func ring(radius: CGFloat) -> SKShapeNode {
            let ring = SKShapeNode(circleOfRadius: radius)
            ring.strokeColor = Palette.accent
            ring.lineWidth = 3
            ring.fillColor = .clear
            content.addChild(ring)
            return ring
        }

        heading("Marbles", y: -30)
        for (name, y) in [(skinName, CGFloat(-30)), (themeName, CGFloat(-150))] {
            name.horizontalAlignmentMode = .right
            name.position = CGPoint(x: size.width - 24, y: y)
            content.addChild(name)
        }
        let skins = MarbleSkin.allCases
        let skinGap = (size.width - 48) / CGFloat(skins.count)
        let skinRing = ring(radius: 29)
        self.skinRing = skinRing
        for (i, skin) in skins.enumerated() {
            let holder = SKNode()
            holder.position = CGPoint(x: 24 + skinGap * (CGFloat(i) + 0.5), y: -84)
            let ball = MarbleNode(radius: 21, skin: skin)
            ball.alpha = skin.unlocked ? 1 : 0.35
            holder.addChild(ball)
            if !skin.unlocked { lockBadge(skin.badgesNeeded, under: holder, offset: 38) }
            content.addChild(holder)
            skinNodes.append((holder, skin))
            if skin == MarbleSkin.current { skinRing.position = holder.position }
        }

        heading("Boards", y: -150)
        let themes = BoardTheme.allCases
        let themeGap = (size.width - 48) / CGFloat(themes.count)
        let themeRing = ring(radius: 36)
        self.themeRing = themeRing
        for (i, theme) in themes.enumerated() {
            let holder = SKNode()
            holder.position = CGPoint(x: 24 + themeGap * (CGFloat(i) + 0.5), y: -206)
            let swatch = themeSwatch(theme, size: 46)
            swatch.alpha = theme.unlocked ? 1 : 0.35
            holder.addChild(swatch)
            if !theme.unlocked { lockBadge(theme.badgesNeeded, under: holder, offset: 42) }
            content.addChild(holder)
            themeNodes.append((holder, theme))
            if theme == BoardTheme.current { themeRing.position = holder.position }
        }

        heading("Badges", y: -280)
        return 290
    }

    private func moveRing(_ ring: SKShapeNode?, to node: SKNode) {
        guard let ring else { return }
        let slide = SKAction.move(to: node.position, duration: 0.2)
        slide.timingMode = .easeOut
        if UIAccessibility.isReduceMotionEnabled { ring.position = node.position; return }
        ring.run(.sequence([slide, .scale(to: 1.15, duration: 0.08), .scale(to: 1, duration: 0.12)]), withKey: "select")
    }

    // MARK: Detail card

    private func showDetail(_ badge: Badge) {
        let unlocked = Badges.has(badge)
        showCard(medalNode(badge, radius: 52, unlocked: unlocked), title: unlocked ? badge.title : "Locked",
                 text: unlocked ? badge.earned : badge.teaser, locked: !unlocked)
    }

    private func showCard(_ medal: SKNode, title: String, text: String, locked: Bool) {
        let unlocked = !locked
        let card = SKNode()
        card.zPosition = 100
        addChild(card)
        let dim = SKSpriteNode(color: UIColor(hex: 0x3B342E).withAlphaComponent(0.3), size: size)
        dim.anchorPoint = .zero
        card.addChild(dim)

        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let panel = SKNode()
        panel.position = center
        card.addChild(panel)
        let lip = SKShapeNode(rectOf: CGSize(width: 300, height: 290), cornerRadius: 30)
        lip.fillColor = UIColor(hex: 0xDCD2C3)
        lip.strokeColor = .clear
        lip.position = CGPoint(x: 0, y: -7)
        panel.addChild(lip)
        let face = SKShapeNode(rectOf: CGSize(width: 300, height: 290), cornerRadius: 30)
        face.fillColor = Palette.tile
        face.strokeColor = .clear
        panel.addChild(face)

        medal.position = CGPoint(x: 0, y: 56)
        panel.addChild(medal)
        if unlocked, !UIAccessibility.isReduceMotionEnabled { medal.run(.rotate(byAngle: .pi * 2, duration: 0.6)) }
        let name = TextNode(title, size: 22, weight: .heavy)
        name.position = CGPoint(x: 0, y: -24)
        panel.addChild(name)

        for (i, line) in wrap(text, width: 250, size: 15).enumerated() {
            let label = TextNode(line, size: 15, weight: .semibold, color: Palette.faintText)
            label.position = CGPoint(x: 0, y: -56 - CGFloat(i) * 20)
            panel.addChild(label)
        }
        let close = TextNode("Tap anywhere to close", size: 12, weight: .bold, color: Palette.faintText.withAlphaComponent(0.7))
        close.position = CGPoint(x: 0, y: -122)
        panel.addChild(close)

        card.alpha = 0
        panel.setScale(0.8)
        card.run(.fadeIn(withDuration: 0.15))
        let pop = SKAction.scale(to: 1, duration: 0.2)
        pop.timingMode = .easeOut
        panel.run(pop)
        detail = card
    }

    /// Splits text into lines that fit a width in the rounded font.
    private func wrap(_ text: String, width: CGFloat, size: CGFloat) -> [String] {
        let font = roundedFont(size, .semibold)
        var lines: [String] = []
        var current = ""
        for word in text.split(separator: " ") {
            let trial = current.isEmpty ? String(word) : current + " " + word
            if (trial as NSString).size(withAttributes: [.font: font]).width > width, !current.isEmpty {
                lines.append(current)
                current = String(word)
            } else {
                current = trial
            }
        }
        if !current.isEmpty { lines.append(current) }
        return lines
    }
}
