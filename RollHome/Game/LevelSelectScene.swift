import SpriteKit

/// One shelf per chapter. Both the tab bar and a horizontal swipe change shelves.
final class LevelSelectScene: SKScene {
    var focusIndex: Int?
    private var chapter = Chapter.kitchen
    private var page = SKNode()
    private var tabs: [SKNode] = []
    private var cells: [(index: Int, rect: CGRect, tile: SKNode)] = []
    private let back = circleButton("chevron.left")
    private var foot = SKNode()
    private var notice: SKNode?
    private var origin: CGPoint?
    private var cover: SKNode?
    private var coverRest = CGPoint.zero
    private var lifting = false
    private var target = 0
    private var bottom: CGFloat { max(16, GameDirector.shared.safeInsets.bottom) }
    private var top: CGFloat { size.height - max(40, GameDirector.shared.safeInsets.top) }
    private var width: CGFloat { min(406, size.width - 36) }
    private var mid: CGFloat { size.width / 2 }
    private var concealed: Bool { chapter == .trust && !Progress.foundMissing }
    private var ink: UIColor { UIColor(hex: 0x3E3444) }
    private var tint: UIColor {
        let colors: [UInt32] = [0x387A77, 0x48754E, 0xAB563D, 0x33788E, 0x454D87, 0x6B4698]
        return UIColor(hex: colors[chapter.rawValue])
    }

    override func didMove(to view: SKView) {
        backgroundColor = Palette.background
        addChild(backdrop(size: size))
        back.position = CGPoint(x: mid - width/2 + 21, y: top - 22)
        addChild(back)
        let label = TextNode("Levels", size: 30, weight: .heavy, color: ink)
        label.horizontalAlignmentMode = .left
        label.position = CGPoint(x: back.position.x + 34, y: top - 21)
        addChild(label)
        let count = GameDirector.shared.levels.count
        let earned = (1...count).reduce(0) { $0 + Progress.stars(for: $1) }
        let total = tile(108, 36, 18, .white)
        total.position = CGPoint(x: mid + width/2 - 54, y: top - 22)
        addChild(total)
        let star = starNode(radius: 11, filled: true)
        star.position.x = -34
        total.addChild(star)
        let value = TextNode("\(earned) / \(count * 3)", size: 15, weight: .heavy, color: ink)
        value.position.x = 12
        total.addChild(value)
        show(Chapter.of(index: focusIndex ?? GameDirector.shared.nextLevelIndex), animate: false)
    }

    private func tile(_ w: CGFloat, _ h: CGFloat, _ radius: CGFloat, _ color: UIColor) -> SKShapeNode {
        let rect = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: radius)
        rect.strokeColor = .clear
        rect.fillColor = color
        return rect
    }

    private func show(_ next: Chapter, animate: Bool = true) {
        let direction: CGFloat = next.rawValue >= chapter.rawValue ? 1 : -1
        chapter = next
        notice?.removeFromParent()
        page.removeFromParent()
        tabs.forEach { $0.removeFromParent() }
        tabs = []
        cells = []
        cover = nil
        page = SKNode()
        addChild(page)
        let step = width / CGFloat(Chapter.allCases.count)
        for option in Chapter.allCases {
            let active = option == chapter
            let tab = tile(step - 6, 42, 17, active ? tint : .white.withAlphaComponent(0.65))
            tab.position = CGPoint(x: mid - width/2 + (CGFloat(option.rawValue) + 0.5)*step, y: top - 82)
            tab.addChild(symbolSprite(option.symbol, size: 18, color: active ? .white : ink.withAlphaComponent(0.6)))
            addChild(tab)
            tabs.append(tab)
        }

        let range = chapter.indices
        let tally = range.reduce(0) { $0 + Progress.stars(for: $1 + 1) }
        let complete = range.filter { Progress.stars(for: $0 + 1) > 0 }.count
        target = range.first(where: { Progress.stars(for: $0 + 1) == 0 })
            ?? range.first(where: { Progress.stars(for: $0 + 1) < 3 }) ?? range.lowerBound
        let heroH = max(94, min(156, (top - bottom - 200) * 0.26))
        let heroY = top - 120 - heroH/2
        let hero = tile(width, heroH, 26, tint)
        hero.position = CGPoint(x: mid, y: heroY)
        page.addChild(hero)
        let left = -width/2 + 21
        func caption(_ title: String, _ y: CGFloat, _ font: CGFloat, _ color: UIColor) {
            let label = TextNode(title, size: font, weight: .heavy, color: color)
            label.horizontalAlignmentMode = .left
            label.position = CGPoint(x: left, y: y)
            let limit = width * 0.63
            if label.frame.width > limit { label.setScale(limit / label.frame.width) }
            hero.addChild(label)
        }
        caption("CHAPTER  0\(chapter.rawValue + 1)", heroH*0.29, 12, UIColor.white.withAlphaComponent(0.8))
        caption(chapter.name, heroH*0.04, min(33, heroH*0.28), .white)
        caption("\(complete)/\(range.count) cleared    ·    \(tally)/\(range.count*3) ★", -heroH*0.24, 14, .white)
        drawMascot(in: hero, height: heroH)

        let columns = chapter == .trust ? 4 : 3
        let rows = (range.count + columns - 1) / columns
        let tight = chapter == .trust
        let boxTop = heroY - heroH/2 - 15
        let boxBottom = bottom + 76
        let dx = (width + 10) / CGFloat(columns)
        let dy = min((boxTop - boxBottom) / CGFloat(rows), dx * (tight ? 1.13 : 1.03))
        let height = max(40, dy - (tight ? 9 : 14))
        let y0 = (boxTop + boxBottom)/2 + CGFloat(rows - 1)*dy/2
        for (i, index) in range.enumerated() {
            let x = mid + (CGFloat(i % columns) - CGFloat(columns - 1)/2)*dx
            let y = y0 - CGFloat(i/columns)*dy
            let rect = CGRect(x: x - dx/2, y: y - dy/2, width: dx, height: dy)
            let current = index == target && index < Progress.unlocked
            let node = makeLevel(index + 1, width: dx - 11, height: height, selected: current)
            node.position = CGPoint(x: x, y: y)
            page.addChild(node)
            cells.append((index, rect, node))
        }
        if concealed {
            let slot = cells[1]
            let outline = tile(dx - 12, height, 15, .clear)
            outline.strokeColor = tint.withAlphaComponent(0.28)
            outline.lineWidth = 2
            outline.position = slot.tile.position
            page.addChild(outline)
            cover = slot.tile
            coverRest = CGPoint(x: cells[0].rect.midX + 6, y: cells[0].rect.midY + 5)
            slot.tile.position = coverRest
            slot.tile.zPosition = 5
            slot.tile.zRotation = -0.08
            if !UIAccessibility.isReduceMotionEnabled {
                slot.tile.run(.repeatForever(.sequence([.wait(forDuration: 2.5), .rotate(byAngle: 0.1, duration: 0.13),
                                                         .rotate(byAngle: -0.1, duration: 0.13)])))
            }
        }
        let locked = target >= Progress.unlocked
        let verb = complete == range.count ? "Replay" : "Play"
        let title = locked ? "Finish level \(range.lowerBound) first" : concealed ? "Find level 46" : "\(verb) level \(target + 1)"
        foot = makeButton(title, width: width)
        foot.position = CGPoint(x: mid, y: bottom + 32)
        if locked { foot.alpha = 0.65 }
        page.addChild(foot)
        if animate && !UIAccessibility.isReduceMotionEnabled {
            page.position.x = direction * 42
            page.alpha = 0
            let slide = SKAction.moveTo(x: 0, duration: 0.19)
            slide.timingMode = .easeOut
            page.run(.group([slide, .fadeIn(withDuration: 0.15)]))
        }
    }

    private func drawMascot(in hero: SKNode, height: CGFloat) {
        let group = SKNode()
        group.position = CGPoint(x: width * 0.314, y: 0)
        group.setScale(min(height/130, width/360))
        group.zPosition = 3
        hero.addChild(group)
        for (i, position) in [(-48,30),(39,35),(-43,-27),(45,-14),(19,-43)].enumerated() {
            let glint = symbolSprite(i % 2 == 0 ? "sparkle" : "circle.fill", size: i % 2 == 0 ? 11 : 5, color: .white)
            glint.alpha = 0.68
            glint.position = CGPoint(x: position.0, y: position.1)
            group.addChild(glint)
        }
        let ball = MarbleNode(radius: 35, skin: .classic)
        ball.position.y = -5
        ball.zRotation = -0.15
        ball.mood = chapter == .night ? .asleep : chapter == .trust ? .surprised : .happy
        group.addChild(ball)
        switch chapter {
        case .kitchen:
            for (x,y,r) in [(-17,33,13),(16,33,13),(0,40,15)] {
                let puff = tile(CGFloat(r*2), CGFloat(r*2), CGFloat(r), .white)
                puff.position = CGPoint(x:x,y:y)
                group.addChild(puff)
            }
            let band = tile(41, 10, 4, UIColor(hex: 0xFFF3DA))
            band.position.y = 24
            group.addChild(band)
        case .trust:
            for sign: CGFloat in [-1,1] {
                let horn = CGMutablePath()
                horn.move(to: CGPoint(x: 12*sign,y:24))
                horn.addQuadCurve(to: CGPoint(x: 32*sign,y:44), control: CGPoint(x: 29*sign,y:33))
                horn.addQuadCurve(to: CGPoint(x: 29*sign,y:13), control: CGPoint(x: 37*sign,y:22))
                let tip = SKShapeNode(path: horn)
                tip.fillColor = UIColor(hex: 0xFFC85A)
                tip.strokeColor = .clear
                tip.zPosition = -1
                group.addChild(tip)
            }
        default:
            let prop = symbolSprite(chapter == .bath ? "bubbles.and.sparkles" : chapter.symbol,
                                    size: 31, color: chapter == .garden ? UIColor(hex: 0xBDDF78) : UIColor(hex: 0xFFE395))
            prop.position = CGPoint(x: 0, y: 34)
            prop.zRotation = 0.18
            group.addChild(prop)
        }
        if !UIAccessibility.isReduceMotionEnabled {
            ball.run(.repeatForever(.sequence([.wait(forDuration: 2.1), .run { [weak ball] in ball?.look(-1, -0.3) }])))
        }
    }

    private func makeLevel(_ number: Int, width w: CGFloat, height h: CGFloat, selected: Bool) -> SKNode {
        let open = number <= Progress.unlocked
        let count = Progress.stars(for: number)
        let radius = min(22, h*0.28)
        let node = SKNode()
        let base = tile(w, h, radius, selected ? UIColor(hex: 0xBE5036) : UIColor(hex: 0xD9CFC1))
        base.position.y = -4
        node.addChild(base)
        let face = tile(w, h, radius, selected ? Palette.marble : open ? .white : UIColor(hex: 0xEAE2D8))
        node.addChild(face)
        let color: UIColor = selected ? .white : open ? ink : UIColor(hex: 0x91877E)
        let label = TextNode("\(number)", size: min(34,h*0.39), weight: .heavy, color: color)
        label.position.y = h * 0.11
        node.addChild(label)
        if open {
            for k in 0..<3 {
                let r = min(h * 0.104, w * 0.103)
                let star = starNode(radius: r, filled: k < count)
                if k >= count { star.fillColor = selected ? UIColor.white.withAlphaComponent(0.46) : Palette.starEmpty }
                star.position = CGPoint(x: CGFloat(k-1) * r * 2.42, y: -h*0.216)
                node.addChild(star)
            }
        } else {
            let lock = symbolSprite("lock.fill", size: min(14, h*0.21), color: color.withAlphaComponent(0.72))
            lock.position.y = -h*0.22
            node.addChild(lock)
        }
        return node
    }

    private func note(_ message: String) {
        notice?.removeFromParent()
        let pill = tile(min(288, width), 40, 20, ink)
        pill.addChild(TextNode(message, size: 15, weight: .bold, color: .white))
        pill.position = CGPoint(x: mid, y: bottom + 88)
        pill.zPosition = 20
        addChild(pill)
        notice = pill
        pill.run(.sequence([.wait(forDuration: 1.8), .fadeOut(withDuration: 0.22), .removeFromParent()]))
        Sound.shared.play(.knock, volume: 0.5)
    }

    private func select(_ index: Int) {
        guard index < Progress.unlocked else { note("Finish level \(index) first"); return }
        Sound.shared.play(.tap)
        Haptics.tap(.light)
        GameDirector.shared.play(index: index)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard origin == nil, let point = touches.first?.location(in: self) else { return }
        origin = point
        lifting = cover != nil && Progress.unlocked >= 46 && cells[0].rect.contains(point)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard lifting, let origin, let point = touches.first?.location(in: self) else { return }
        cover?.position = CGPoint(x: coverRest.x + point.x-origin.x, y: coverRest.y + point.y-origin.y)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let start = origin, let end = touches.first?.location(in: self) else { return }
        origin = nil
        finish(start, end)
    }

    private func finish(_ start: CGPoint, _ end: CGPoint) {
        defer { lifting = false }
        if lifting {
            if start.distance(to: end) > 36 {
                Progress.foundMissing = true
                Haptics.success()
                Sound.shared.play(.pop)
                show(.trust, animate: false)
                pressPulse(cells[0].tile)
            } else {
                cover?.position = coverRest
                note("That tile feels loose.")
            }
            return
        }
        if abs(end.x - start.x) > max(42, abs(end.y - start.y)) {
            if let next = Chapter(rawValue: chapter.rawValue + (end.x < start.x ? 1 : -1)) { show(next) }
            return
        }
        guard start.distance(to: end) < 18 else { return }
        if back.hit(end, slop: 8) { GameDirector.shared.showHome(); return }
        if let i = tabs.firstIndex(where: { $0.hit(end, slop: 3) }) {
            Haptics.tap(.light)
            show(Chapter.allCases[i])
        } else if foot.hit(end, slop: 6) {
            if target >= Progress.unlocked { show(Chapter.of(index: GameDirector.shared.nextLevelIndex)) }
            else if concealed { note("Two levels share a seat.") }
            else { select(target) }
        } else if let slot = cells.first(where: { $0.rect.contains(end) }) {
            if concealed && slot.index <= 46 { note(Progress.unlocked < 46 ? "Finish level 45 first" : "Two levels share a seat."); return }
            pressPulse(slot.tile)
            select(slot.index)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        origin = nil
        lifting = false
        cover?.position = coverRest
    }
}
