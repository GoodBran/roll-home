import SpriteKit

/// The badge room: pins sorted by family, and the looks they pay for on a second tab.
/// Tap a pin to read what it was for or, while it is locked, a teaser that doubles as a hint.
final class BadgesScene: SKScene {
    private enum Tab: Int, CaseIterable {
        case badges, looks
        var title: String { self == .badges ? "Badges" : "Looks" }
    }

    private var tab = Tab.badges
    private var content = SKNode()
    private var tabBar = SKNode()
    private var medals: [(node: SKNode, badge: Badge)] = []
    private var skinNodes: [(node: SKNode, skin: MarbleSkin)] = []
    private var themeNodes: [(node: SKNode, theme: BoardTheme)] = []
    private var skinRing: SKShapeNode?
    private var themeRing: SKShapeNode?
    private var backButton: SKNode?
    private var detail: SKNode?
    private var contentHeight: CGFloat = 0
    private var viewTop: CGFloat = 0
    private var dragStart: CGPoint?
    private var dragOrigin: CGFloat = 0
    private var dragged = false
    private var lastDrag: (y: CGFloat, time: TimeInterval)?
    private var velocity: CGFloat = 0

    private var top: CGFloat { size.height - max(GameDirector.shared.safeInsets.top, 40) }
    private var width: CGFloat { min(406, size.width - 36) }
    private var left: CGFloat { (size.width - width) / 2 }

    override func didMove(to view: SKView) {
        backgroundColor = Palette.background
        anchorPoint = .zero
        addChild(backdrop(size: size))
        Badges.unlock(.curious)

        // A header strip that the pins scroll under.
        viewTop = top - 56
        let header = SKSpriteNode(color: UIColor(hex: 0xF8F4ED), size: CGSize(width: size.width, height: size.height - viewTop))
        header.anchorPoint = .zero
        header.position = CGPoint(x: 0, y: viewTop)
        header.zPosition = 50
        addChild(header)
        let back = circleButton("chevron.left")
        back.position = CGPoint(x: left + 21, y: top - 22)
        back.zPosition = 51
        addChild(back)
        backButton = back
        show(.badges)
    }

    private func show(_ next: Tab) {
        tab = next
        buildTabBar()
        content.removeFromParent()
        content = SKNode()
        medals = []
        skinNodes = []
        themeNodes = []
        content.position = CGPoint(x: 0, y: viewTop)
        addChild(content)
        contentHeight = next == .badges ? buildBadges() : buildLooks()
    }

    private func buildTabBar() {
        tabBar.removeFromParent()
        tabBar = SKNode()
        tabBar.position = CGPoint(x: size.width / 2, y: top - 22)
        tabBar.zPosition = 51
        let strip = SKShapeNode(rectOf: CGSize(width: 212, height: 42), cornerRadius: 21)
        strip.fillColor = UIColor(hex: 0xE9E1D5)
        strip.strokeColor = .clear
        tabBar.addChild(strip)
        for option in Tab.allCases {
            let x: CGFloat = option == .badges ? -52 : 52
            if option == tab {
                let plate = SKShapeNode(rectOf: CGSize(width: 102, height: 36), cornerRadius: 18)
                plate.fillColor = Palette.tile
                plate.strokeColor = .clear
                plate.position.x = x
                tabBar.addChild(plate)
            }
            let label = TextNode(option.title, size: 17, weight: .heavy, color: option == tab ? Palette.text : Palette.faintText)
            label.position.x = x
            tabBar.addChild(label)
        }
        addChild(tabBar)
    }

    private func text(_ string: String, size: CGFloat, weight: UIFont.Weight = .heavy, color: UIColor = Palette.text,
                      x: CGFloat, y: CGFloat, align: SKLabelHorizontalAlignmentMode = .left, in parent: SKNode? = nil) {
        let label = TextNode(string, size: size, weight: weight, color: color)
        label.horizontalAlignmentMode = align
        label.position = CGPoint(x: x, y: y)
        (parent ?? content).addChild(label)
    }

    private func panel(_ rect: CGRect) {
        for (color, dy) in [(UIColor(hex: 0xDCD2C3), CGFloat(-5)), (Palette.tile, 0)] {
            let plate = SKShapeNode(rect: rect.offsetBy(dx: 0, dy: dy), cornerRadius: 26)
            plate.fillColor = color
            plate.strokeColor = .clear
            content.addChild(plate)
        }
    }

    // MARK: Badges

    /// Builds the wall of pins and returns its height.
    private func buildBadges() -> CGFloat {
        buildSummary()
        var y: CGFloat = -152
        var order = 0
        for family in BadgeFamily.allCases {
            let badges = Badge.allCases.filter { $0.family == family }.enumerated()
                .sorted { (Badges.levelIndex($0.element) ?? -1, $0.offset) < (Badges.levelIndex($1.element) ?? -1, $1.offset) }.map(\.element)
            text(family.title, size: 20, x: left + 4, y: y)
            text("\(badges.filter(Badges.has).count)/\(badges.count)", size: 15, color: Palette.faintText, x: left + width - 4, y: y, align: .right)
            y -= 22
            let columns = 3
            let cell = CGSize(width: width / CGFloat(columns), height: 138)
            for (i, badge) in badges.enumerated() {
                let node = pin(badge, width: cell.width)
                node.position = CGPoint(x: left + cell.width * (CGFloat(i % columns) + 0.5), y: y - CGFloat(i / columns) * cell.height - 50)
                content.addChild(node)
                medals.append((node, badge))
                popIn(node, order: order)
                order += 1
            }
            y -= CGFloat((badges.count + columns - 1) / columns) * cell.height + 28
        }
        return -y
    }

    /// How many are collected, and what the next few will buy.
    private func buildSummary() {
        let count = Badges.count
        let rect = CGRect(x: left, y: -116, width: width, height: 104)
        panel(rect)
        text("\(count) of \(Badge.allCases.count) collected", size: 20, x: left + 22, y: -38)
        let looks = MarbleSkin.allCases.map { ($0.badgesNeeded, $0.name) } + BoardTheme.allCases.map { ($0.badgesNeeded, "\($0.name) board") }
        let next = looks.filter { $0.0 > count }.min { $0.0 < $1.0 }
        let previous = looks.map(\.0).filter { $0 <= count }.max() ?? 0
        let line = next.map { "\($0.0 - count) more to unlock \($0.1)" } ?? "Every look is yours."
        text(line, size: 14, weight: .semibold, color: Palette.faintText, x: left + 22, y: -62)
        let bar = width - 44 - 58
        let fraction = next.map { CGFloat(count - previous) / CGFloat($0.0 - previous) } ?? 1
        for (color, length) in [(UIColor(hex: 0xEDE6DB), bar), (Palette.star, max(10, bar * fraction))] {
            let track = SKShapeNode(rect: CGRect(x: left + 22, y: -96, width: length, height: 10), cornerRadius: 5)
            track.fillColor = color
            track.strokeColor = .clear
            content.addChild(track)
        }
        let prize: SKNode
        if let skin = MarbleSkin.allCases.first(where: { $0.badgesNeeded == next?.0 }) {
            prize = MarbleNode(radius: 22, skin: skin)
        } else if let theme = BoardTheme.allCases.first(where: { $0.badgesNeeded == next?.0 }) {
            prize = themeSwatch(theme, size: 42)
        } else {
            prize = MarbleNode(radius: 22, skin: .gold)
        }
        prize.position = CGPoint(x: left + width - 44, y: -64)
        content.addChild(prize)
    }

    private func pin(_ badge: Badge, width: CGFloat) -> SKNode {
        let node = SKNode()
        let earned = Badges.has(badge)
        let art = badgeNode(badge, radius: 38, state: Badges.state(badge))
        node.addChild(art)
        guard earned || !badge.secret else { return node }
        let progress = earned ? nil : Badges.progress(badge)
        let lines = wrap(badge.title, width: width - 10, size: 13)
        for (i, line) in lines.enumerated() {
            text(line, size: 13, weight: .bold, color: earned ? Palette.text : Palette.faintText, x: 0, y: -58 - CGFloat(i) * 15, align: .center, in: node)
        }
        if let progress {
            text("\(progress.done)/\(progress.goal)", size: 12, color: UIColor(hex: 0xA0761B), x: 0, y: -58 - CGFloat(lines.count) * 15, align: .center, in: node)
        }
        return node
    }

    private func popIn(_ node: SKNode, order: Int) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        node.setScale(0.5)
        node.alpha = 0
        let pop = SKAction.group([.scale(to: 1, duration: 0.25), .fadeIn(withDuration: 0.15)])
        pop.timingMode = .easeOut
        node.run(.sequence([.wait(forDuration: 0.018 * Double(order)), pop]))
    }

    // MARK: Scrolling

    private var scrollRange: ClosedRange<CGFloat> {
        let visible = viewTop - max(GameDirector.shared.safeInsets.bottom, 16)
        return viewTop...(viewTop + max(0, contentHeight - visible))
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
        if tabBar.hit(point, slop: 4) {
            let next: Tab = point.x < tabBar.position.x ? .badges : .looks
            guard next != tab else { return }
            Sound.shared.play(.tap)
            Haptics.tap(.light)
            show(next)
            return
        }
        guard point.y < viewTop else { return }
        let local = convert(point, to: content)
        // A rolling skin has a sheet of markings much wider than its circular mask.
        // Hit the visible cell, so a neighbour's hidden artwork can't steal the tap.
        func hitCell(_ node: SKNode) -> Bool {
            abs(local.x - node.position.x) <= width / 6 && (-72...48).contains(local.y - node.position.y)
        }
        for item in skinNodes where hitCell(item.node) {
            pressPulse(item.node)
            if item.skin.unlocked {
                Sound.shared.play(.pop, volume: 0.6)
                MarbleSkin.current = item.skin
                moveRing(skinRing, to: item.node)
            } else {
                Sound.shared.play(.knock, volume: 0.4)
                showCard(MarbleNode(radius: 46, skin: item.skin), title: item.skin.name, caption: "NEW MARBLE",
                         text: "Collect \(item.skin.badgesNeeded) badges to unlock this marble. You have \(Badges.count).")
            }
            return
        }
        for item in themeNodes where hitCell(item.node) {
            pressPulse(item.node)
            if item.theme.unlocked {
                Sound.shared.play(.pop, volume: 0.6)
                BoardTheme.current = item.theme
                moveRing(themeRing, to: item.node)
            } else {
                Sound.shared.play(.knock, volume: 0.4)
                showCard(themeSwatch(item.theme, size: 92), title: item.theme.name, caption: "NEW BOARD",
                         text: "Collect \(item.theme.badgesNeeded) badges to unlock this board. You have \(Badges.count).")
            }
            return
        }
        for medal in medals where hitCell(medal.node) {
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

    // MARK: Looks

    /// Marbles and boards to choose from, three across. Returns the height it takes.
    private func buildLooks() -> CGFloat {
        let columns = 3
        let cell = CGSize(width: width / CGFloat(columns), height: 124)
        var order = 0
        func ring(_ size: CGSize, corner: CGFloat) -> SKShapeNode {
            let ring = SKShapeNode(rectOf: size, cornerRadius: corner)
            ring.strokeColor = Palette.accent
            ring.lineWidth = 3.5
            ring.fillColor = .clear
            content.addChild(ring)
            return ring
        }
        func grid<Item>(_ title: String, _ items: [Item], from y: CGFloat, art: (Item) -> SKNode, name: (Item) -> String,
                        needs: (Item) -> Int, open: (Item) -> Bool, add: (SKNode, Item) -> Void) -> CGFloat {
            let rows = (items.count + columns - 1) / columns
            text(title, size: 20, x: left + 4, y: y)
            panel(CGRect(x: left, y: y - 22 - CGFloat(rows) * cell.height - 6, width: width, height: CGFloat(rows) * cell.height + 6))
            for (i, item) in items.enumerated() {
                let node = SKNode()
                node.position = CGPoint(x: left + cell.width * (CGFloat(i % columns) + 0.5), y: y - 22 - CGFloat(i / columns) * cell.height - 53)
                let picture = art(item)
                picture.alpha = open(item) ? 1 : 0.35
                node.addChild(picture)
                text(name(item), size: 14, weight: .bold, color: open(item) ? Palette.text : Palette.faintText, x: 0, y: -46, align: .center, in: node)
                if !open(item) {
                    let lock = symbolSprite("lock.fill", size: 11, color: Palette.faintText)
                    lock.position = CGPoint(x: -10, y: -62)
                    node.addChild(lock)
                    text("\(needs(item))", size: 12, color: Palette.faintText, x: 6, y: -62, align: .center, in: node)
                }
                content.addChild(node)
                add(node, item)
                popIn(node, order: order)
                order += 1
            }
            return y - 22 - CGFloat(rows) * cell.height - 6 - 36
        }
        let skinRing = ring(CGSize(width: 70, height: 70), corner: 35)
        let themeRing = ring(CGSize(width: 64, height: 66), corner: 18)
        skinRing.zPosition = 1
        themeRing.zPosition = 1
        self.skinRing = skinRing
        self.themeRing = themeRing
        var y = grid("Marbles", MarbleSkin.allCases, from: -34, art: { MarbleNode(radius: 27, skin: $0) }, name: \.name,
                     needs: \.badgesNeeded, open: \.unlocked, add: { skinNodes.append(($0, $1)) })
        y = grid("Boards", BoardTheme.allCases, from: y, art: { themeSwatch($0, size: 50) }, name: \.name,
                 needs: \.badgesNeeded, open: \.unlocked, add: { themeNodes.append(($0, $1)) })
        skinNodes.first { $0.skin == MarbleSkin.current }.map { skinRing.position = $0.node.position }
        themeNodes.first { $0.theme == BoardTheme.current }.map { themeRing.position = $0.node.position }
        return -y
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
        let earned = Badges.has(badge)
        let place = Badges.levelIndex(badge).map { "\(Chapter.of(index: $0).name)  ·  Level \($0 + 1)" }
        let progress = Badges.progress(badge)
        showCard(badgeNode(badge, radius: 58, state: Badges.state(badge)),
                 title: earned || !badge.secret ? badge.title : "Still a secret",
                 caption: earned ? place ?? badge.family.title : progress.map { "\($0.done) of \($0.goal)" } ?? badge.family.title,
                 text: earned ? badge.earned : badge.teaser, celebrate: earned)
    }

    private func showCard(_ medal: SKNode, title: String, caption: String, text: String, celebrate: Bool = false) {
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
        let lip = SKShapeNode(rectOf: CGSize(width: 306, height: 330), cornerRadius: 30)
        lip.fillColor = UIColor(hex: 0xDCD2C3)
        lip.strokeColor = .clear
        lip.position = CGPoint(x: 0, y: -7)
        panel.addChild(lip)
        let face = SKShapeNode(rectOf: CGSize(width: 306, height: 330), cornerRadius: 30)
        face.fillColor = Palette.tile
        face.strokeColor = .clear
        panel.addChild(face)

        medal.position = CGPoint(x: 0, y: 70)
        panel.addChild(medal)
        if celebrate, !UIAccessibility.isReduceMotionEnabled {
            // Turn over like a coin.
            medal.run(.sequence([.scaleX(to: 0, duration: 0.14), .scaleX(to: -1, duration: 0.14), .scaleX(to: 0, duration: 0.12), .scaleX(to: 1, duration: 0.16)]))
        }
        let name = TextNode(title, size: 23, weight: .heavy)
        name.position = CGPoint(x: 0, y: -32)
        if name.frame.width > 270 { name.setScale(270 / name.frame.width) }
        panel.addChild(name)
        self.text(caption, size: 13, weight: .heavy, color: UIColor(hex: 0xA0761B), x: 0, y: -57, align: .center, in: panel)

        for (i, line) in wrap(text, width: 250, size: 15).enumerated() {
            let label = TextNode(line, size: 15, weight: .semibold, color: Palette.faintText)
            label.position = CGPoint(x: 0, y: -83 - CGFloat(i) * 20)
            panel.addChild(label)
        }
        let close = TextNode("Tap anywhere to close", size: 12, weight: .bold, color: Palette.faintText.withAlphaComponent(0.7))
        close.position = CGPoint(x: 0, y: -142)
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
