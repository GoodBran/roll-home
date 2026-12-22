import SpriteKit

/// The level map: one page per chapter, each a tray with nine levels along a winding track.
/// Drag sideways or tap a chapter's icon to turn the page. The marble waits on the next level.
final class LevelSelectScene: SKScene {
    /// Opens on this level's chapter instead of the next level's.
    var focusIndex: Int?

    private var chapter = Chapter.kitchen
    private let pager = SKNode()
    private var pages: [Chapter: ChapterPage] = [:]
    private let back = circleButton("chevron.left")
    private var tabs = SKNode()
    private var foot = SKNode()
    private var notice: SKNode?

    private enum Drag { case undecided, paging, lifting }
    private var drag: (kind: Drag, start: CGPoint, last: CGPoint, time: TimeInterval, speed: CGFloat)?

    private var levels: [Level] { GameDirector.shared.levels }
    private var bottom: CGFloat { max(16, GameDirector.shared.safeInsets.bottom) }
    private var top: CGFloat { size.height - max(40, GameDirector.shared.safeInsets.top) }
    private var width: CGFloat { min(406, size.width - 36) }
    private var mid: CGFloat { size.width / 2 }
    private var page: ChapterPage { pages[chapter] ?? makePage(chapter) }

    override func didMove(to view: SKView) {
        addChild(pager)
        back.position = CGPoint(x: mid - width / 2 + 21, y: top - 22)
        back.zPosition = 20
        addChild(back)

        let earned = levels.indices.reduce(0) { $0 + Progress.stars(for: $1 + 1) }
        let value = TextNode("\(earned) / \(levels.count * 3)", size: 15, weight: .heavy)
        let pill = value.frame.width + 54
        let total = SKShapeNode(rectOf: CGSize(width: pill, height: 36), cornerRadius: 18)
        total.fillColor = .white
        total.strokeColor = .clear
        total.position = CGPoint(x: mid + width / 2 - pill / 2, y: top - 22)
        total.zPosition = 20
        let star = starNode(radius: 11, filled: true)
        star.position.x = -pill / 2 + 22
        total.addChild(star)
        value.position.x = 12
        total.addChild(value)
        addChild(total)

        show(Chapter.of(index: focusIndex ?? GameDirector.shared.nextLevelIndex), animate: false)
    }

    // MARK: Pages

    private func offset(_ chapter: Chapter) -> CGFloat { CGFloat(chapter.rawValue) * size.width }

    @discardableResult
    private func makePage(_ chapter: Chapter) -> ChapterPage {
        if let page = pages[chapter] { return page }
        let page = ChapterPage(chapter, size: size, width: width, top: top - 48, bottom: bottom + 136)
        page.position.x = offset(chapter)
        pager.addChild(page)
        pages[chapter] = page
        return page
    }

    private func show(_ next: Chapter, animate: Bool = true) {
        let from = pager.position.x
        chapter = next
        backgroundColor = next.backBottom
        notice?.removeFromParent()
        makePage(next)
        buildTabs()
        buildFoot()
        let rest = -offset(next)
        let settle = { [weak self] in
            guard let self else { return }
            // Keep only the neighbours a drag could bring in.
            for (key, page) in self.pages where abs(key.rawValue - self.chapter.rawValue) > 1 {
                page.removeFromParent()
                self.pages[key] = nil
            }
            for step in [-1, 1] { Chapter(rawValue: self.chapter.rawValue + step).map { _ = self.makePage($0) } }
        }
        pager.removeAction(forKey: "turn")
        guard animate, !UIAccessibility.isReduceMotionEnabled else {
            pager.position.x = rest
            settle()
            return
        }
        // A tap on a far tab turns one page, not five.
        if abs(from - rest) > size.width { pager.position.x = rest + (from > rest ? size.width : -size.width) }
        let slide = SKAction.moveTo(x: rest, duration: 0.24)
        slide.timingMode = .easeOut
        pager.run(.sequence([slide, .run(settle)]), withKey: "turn")
    }

    private func buildTabs() {
        tabs.removeFromParent()
        tabs = SKNode()
        tabs.position = CGPoint(x: mid, y: bottom + 98)
        tabs.zPosition = 20
        let strip = SKShapeNode(rectOf: CGSize(width: width, height: 48), cornerRadius: 24)
        strip.fillColor = UIColor.white.withAlphaComponent(chapter.isDark ? 0.14 : 0.72)
        strip.strokeColor = .clear
        tabs.addChild(strip)
        for option in Chapter.allCases {
            let spot = tabX(option)
            let active = option == chapter
            if active {
                let plate = SKShapeNode(rectOf: CGSize(width: tabStep - 6, height: 40), cornerRadius: 20)
                plate.fillColor = option.tint
                plate.strokeColor = .clear
                plate.position.x = spot
                tabs.addChild(plate)
            }
            let reached = option.indices.contains { Progress.isOpen($0 + 1) }
            let icon = symbolSprite(option.symbol, size: 17, color: active ? .white : chapter.ink)
            icon.alpha = active ? 1 : reached ? 0.75 : 0.3
            icon.position.x = spot
            tabs.addChild(icon)
        }
        addChild(tabs)
    }

    private var tabStep: CGFloat { (width - 8) / CGFloat(Chapter.allCases.count) }
    private func tabX(_ option: Chapter) -> CGFloat {
        (CGFloat(option.rawValue) - CGFloat(Chapter.allCases.count - 1) / 2) * tabStep
    }

    private var footAction: () -> Void = {}

    private func buildFoot() {
        foot.removeFromParent()
        let page = page
        let next = GameDirector.shared.nextLevelIndex
        let title: String
        if page.concealed, Progress.isOpen(page.chapter.indices.lowerBound + 1) {
            title = "Find level \(page.chapter.indices.lowerBound + 1)"
            footAction = { [weak self] in self?.note("Two levels share a seat.") }
        } else if !Progress.isOpen(page.target + 1) {
            title = "Back to level \(next + 1)"
            footAction = { [weak self] in self?.show(Chapter.of(index: next)) }
        } else {
            title = "\(Progress.stars(for: page.target + 1) > 0 ? "Replay" : "Play") level \(page.target + 1)"
            footAction = { [weak self] in self?.select(page.target) }
        }
        foot = makeButton(title, width: width, color: chapter.tint)
        foot.position = CGPoint(x: mid, y: bottom + 32)
        foot.zPosition = 20
        addChild(foot)
    }

    private func note(_ message: String) {
        notice?.removeFromParent()
        let label = TextNode(message, size: 15, weight: .bold, color: .white)
        let pill = SKShapeNode(rectOf: CGSize(width: label.frame.width + 40, height: 40), cornerRadius: 20)
        pill.fillColor = UIColor(hex: 0x3E3444)
        pill.strokeColor = UIColor.white.withAlphaComponent(0.2)
        pill.addChild(label)
        pill.position = CGPoint(x: mid, y: bottom + 148)
        pill.zPosition = 30
        addChild(pill)
        notice = pill
        pill.run(.sequence([.wait(forDuration: 1.8), .fadeOut(withDuration: 0.22), .removeFromParent()]))
        Sound.shared.play(.knock, volume: 0.5)
    }

    private func select(_ index: Int) {
        guard Progress.isOpen(index + 1) else {
            note("Finish level \(Progress.frontier) first")
            return
        }
        Sound.shared.play(.tap)
        Haptics.tap(.light)
        GameDirector.shared.play(index: index)
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard drag == nil, let touch = touches.first else { return }
        let point = touch.location(in: self)
        let lifting = page.canLift(at: convert(point, to: page))
        drag = (lifting ? .lifting : .undecided, point, point, touch.timestamp, 0)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard var drag = drag, let touch = touches.first else { return }
        let point = touch.location(in: self)
        let dx = point.x - drag.start.x, dy = point.y - drag.start.y
        if drag.kind == .undecided, abs(dx) > 12, abs(dx) > abs(dy) {
            drag.kind = .paging
            pager.removeAction(forKey: "turn")
        }
        let elapsed = max(touch.timestamp - drag.time, 1.0 / 120)
        drag.speed = drag.speed * 0.4 + (point.x - drag.last.x) / CGFloat(elapsed) * 0.6
        drag.last = point
        drag.time = touch.timestamp
        switch drag.kind {
        case .paging:
            let atEnd = Chapter(rawValue: chapter.rawValue + (dx < 0 ? 1 : -1)) == nil
            pager.position.x = -offset(chapter) + dx * (atEnd ? 0.25 : 1)
        case .lifting: page.lift(dx, dy)
        case .undecided: break
        }
        self.drag = drag
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let drag, let touch = touches.first else { return }
        self.drag = nil
        let end = touch.location(in: self)
        let dx = end.x - drag.start.x
        switch drag.kind {
        case .lifting:
            if drag.start.distance(to: end) > 36 {
                Progress.foundMissing = true
                Haptics.success()
                Sound.shared.play(.pop)
                pages[chapter]?.removeFromParent()
                pages[chapter] = nil
                show(chapter, animate: false)
                page.pulse(0)
            } else {
                page.lift(0, 0)
                note("That tile feels loose.")
            }
        case .paging:
            let speed = touch.timestamp - drag.time < 0.1 ? drag.speed : 0
            let turned = abs(dx) > size.width * 0.28 || (abs(speed) > 350 && speed * dx > 0)
            let next = turned ? Chapter(rawValue: chapter.rawValue + (dx < 0 ? 1 : -1)) : nil
            if next != nil { Haptics.tap(.light) }
            show(next ?? chapter)
        case .undecided:
            if abs(dx) > 42, abs(dx) > abs(end.y - drag.start.y) {
                Chapter(rawValue: chapter.rawValue + (dx < 0 ? 1 : -1)).map { show($0) }
            } else if drag.start.distance(to: end) < 18 {
                tap(end)
            }
        }
    }

    private func tap(_ point: CGPoint) {
        if back.hit(point, slop: 8) {
            pressPulse(back)
            Sound.shared.play(.tap)
            GameDirector.shared.showHome()
        } else if abs(point.y - tabs.position.y) < 28,
                  let option = Chapter.allCases.min(by: { abs(tabX($0) + mid - point.x) < abs(tabX($1) + mid - point.x) }) {
            guard option != chapter else { return }
            Haptics.tap(.light)
            show(option)
        } else if foot.hit(point, slop: 6) {
            pressPulse(foot)
            footAction()
        } else if let slot = page.slot(at: convert(point, to: page)) {
            let index = chapter.indices.lowerBound + slot
            if page.concealed, slot < 2 {
                note(Progress.isOpen(chapter.indices.lowerBound + 1) ? "Two levels share a seat." : "Finish level \(Progress.frontier) first")
                return
            }
            page.pulse(slot)
            select(index)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let drag else { return }
        self.drag = nil
        if drag.kind == .lifting { page.lift(0, 0) }
        if drag.kind == .paging { show(chapter) }
    }
}

/// A chapter's page: its backdrop, sign and mascot, and nine levels on a tray in its colours.
private final class ChapterPage: SKNode {
    let chapter: Chapter
    /// The first level here still missing a star, or the first one when all is done.
    let target: Int
    /// The first tile of Trust Issues hides under its neighbour until someone moves it.
    let concealed: Bool

    private var tiles: [SKNode] = []
    private var rects: [CGRect] = []
    private var coverRest = CGPoint.zero
    /// The tray keeps the chapter's colours whatever board theme is chosen. Only these two are dark.
    private var darkTray: Bool { chapter == .night || chapter == .trust }

    init(_ chapter: Chapter, size: CGSize, width: CGFloat, top: CGFloat, bottom: CGFloat) {
        self.chapter = chapter
        let range = chapter.indices
        target = range.first { Progress.stars(for: $0 + 1) == 0 } ?? range.first { Progress.stars(for: $0 + 1) < 3 } ?? range.lowerBound
        concealed = chapter == .trust && !Progress.foundMissing
        super.init()
        addChild(chapterBackdrop(chapter, size: size))

        let mid = size.width / 2
        let left = mid - width / 2
        let signHeight: CGFloat = 92
        addSign(left: left, right: mid + width / 2, top: top, height: signHeight)

        // Leave room under the tray for its lip.
        let tray = CGRect(x: left, y: bottom + 8, width: width, height: top - signHeight - bottom - 8)
        addTray(tray)
        let inner = tray.insetBy(dx: 12, dy: 12)
        let dx = inner.width / 3, dy = inner.height / 3
        for i in 0..<range.count {
            let row = i / 3
            // The track doubles back on the middle row.
            let column = row == 1 ? 2 - i % 3 : i % 3
            rects.append(CGRect(x: inner.minX + CGFloat(column) * dx, y: inner.maxY - CGFloat(row + 1) * dy, width: dx, height: dy))
        }
        addTrack(done: range.prefix { Progress.stars(for: $0 + 1) > 0 }.count)
        let tileSize = CGSize(width: dx - 22, height: min(dy - 22, (dx - 22) * 1.04))
        let next = GameDirector.shared.nextLevelIndex
        for (i, index) in range.enumerated() {
            let tile = makeTile(index + 1, size: tileSize, next: index == next)
            tile.position = CGPoint(x: rects[i].midX, y: rects[i].midY)
            tile.zPosition = 3
            addChild(tile)
            tiles.append(tile)
        }
        if concealed { conceal(tileSize) }
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    // MARK: Building

    private func addSign(left: CGFloat, right: CGFloat, top: CGFloat, height: CGFloat) {
        let range = chapter.indices
        let name = TextNode(chapter.name, size: 33, weight: .heavy, color: chapter.ink)
        name.horizontalAlignmentMode = .left
        name.position = CGPoint(x: left + 4, y: top - 27)
        addChild(name)

        let mood = TextNode(chapter.mood, size: 13, weight: .heavy, color: .white)
        let pill = SKShapeNode(rectOf: CGSize(width: mood.frame.width + 22, height: 24), cornerRadius: 12)
        pill.fillColor = chapter.tint
        pill.strokeColor = .clear
        pill.position = CGPoint(x: left + 4 + (mood.frame.width + 22) / 2, y: top - 62)
        pill.addChild(mood)
        addChild(pill)

        let earned = range.reduce(0) { $0 + Progress.stars(for: $1 + 1) }
        let star = starNode(radius: 8, filled: true)
        star.position = CGPoint(x: left + mood.frame.width + 47, y: top - 62)
        addChild(star)
        let tally = TextNode("\(earned)/\(range.count * 3)", size: 15, weight: .heavy, color: chapter.ink)
        tally.horizontalAlignmentMode = .left
        tally.position = CGPoint(x: star.position.x + 13, y: top - 62)
        addChild(tally)

        // The mascot peeks over the edge of the tray.
        let mascot = chapterMascot(chapter)
        mascot.position = CGPoint(x: right - 56, y: top - height + 31)
        addChild(mascot)
    }

    private func addTray(_ rect: CGRect) {
        func plate(_ rect: CGRect, _ color: UIColor) -> SKShapeNode {
            let plate = SKShapeNode(rect: rect, cornerRadius: 30)
            plate.fillColor = color
            plate.strokeColor = .clear
            addChild(plate)
            return plate
        }
        _ = plate(rect.offsetBy(dx: 0, dy: -7), chapter.side)
        _ = plate(rect, chapter.board)
        let lit = plate(rect.insetBy(dx: 1.5, dy: 1.5), .clear)
        lit.strokeColor = UIColor.white.withAlphaComponent(darkTray ? 0.14 : 0.5)
        lit.lineWidth = 2
    }

    /// A groove from the first level to the last, filled in as far as the levels are cleared.
    private func addTrack(done: Int) {
        func track(to last: Int) -> CGPath {
            let path = CGMutablePath()
            path.move(to: center(0))
            for i in 1...max(1, last) { path.addLine(to: center(i)) }
            return path
        }
        func line(_ path: CGPath, _ color: UIColor, _ width: CGFloat) {
            let line = SKShapeNode(path: path)
            line.strokeColor = color
            line.lineWidth = width
            line.lineCap = .round
            line.lineJoin = .round
            line.zPosition = 1
            addChild(line)
        }
        line(track(to: 8), chapter.side.withAlphaComponent(0.75), 16)
        if done > 0 { line(track(to: min(done, 8)), Palette.star, 8) }
    }

    private func center(_ i: Int) -> CGPoint { CGPoint(x: rects[i].midX, y: rects[i].midY) }

    private func makeTile(_ number: Int, size: CGSize, next: Bool) -> SKNode {
        let w = size.width, h = size.height
        let open = Progress.isOpen(number)
        let stars = Progress.stars(for: number)
        let perfect = stars == 3
        let radius = min(24, h * 0.28)
        let node = SKNode()
        func plate(_ color: UIColor, y: CGFloat = 0) {
            let plate = SKShapeNode(rectOf: size, cornerRadius: radius)
            plate.fillColor = color
            plate.strokeColor = .clear
            plate.position.y = y
            node.addChild(plate)
        }
        let ink: UIColor
        if next {
            plate(UIColor(hex: 0xBE5036), y: -5)
            plate(Palette.marble)
            ink = .white
        } else if perfect {
            plate(UIColor(hex: 0xD69226), y: -5)
            plate(UIColor(hex: 0xFFF1C9))
            ink = UIColor(hex: 0x6B4A12)
        } else if open {
            plate(UIColor(hex: 0xC9BDAE), y: -5)
            plate(.white)
            ink = UIColor(hex: 0x3E3444)
        } else {
            // Opaque, so the track passes under it.
            plate(chapter.board)
            plate(chapter.side.withAlphaComponent(0.6))
            ink = darkTray ? UIColor.white.withAlphaComponent(0.62) : UIColor(hex: 0x3E3444, alpha: 0.62)
        }
        let label = TextNode("\(number)", size: min(34, h * 0.4), weight: .heavy, color: ink)
        label.position.y = h * 0.12
        node.addChild(label)
        guard open else {
            let lock = symbolSprite("lock.fill", size: min(13, h * 0.17), color: ink)
            lock.position.y = -h * 0.24
            node.addChild(lock)
            return node
        }
        let r = min(h * 0.1, w * 0.1)
        for k in 0..<3 {
            let star = starNode(radius: r, filled: k < stars)
            if k >= stars { star.fillColor = next ? UIColor.white.withAlphaComponent(0.45) : Palette.starEmpty }
            star.position = CGPoint(x: CGFloat(k - 1) * r * 2.4, y: -h * 0.24)
            node.addChild(star)
        }
        if next, !(concealed && number <= chapter.indices.lowerBound + 2) { seatMarble(on: node, size: size) }
        return node
    }

    /// The player's own marble, waiting on the next level.
    private func seatMarble(on tile: SKNode, size: CGSize) {
        let ball = MarbleNode(radius: 14)
        ball.position = CGPoint(x: size.width / 2 - 13, y: size.height / 2 + 5)
        ball.zPosition = 2
        tile.addChild(ball)
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let up = SKAction.moveBy(x: 0, y: 7, duration: 0.2), down = SKAction.moveBy(x: 0, y: -7, duration: 0.18)
        up.timingMode = .easeOut
        down.timingMode = .easeIn
        ball.run(.repeatForever(.sequence([.wait(forDuration: 1.5), up, down, .run { [weak ball] in ball?.squash(horizontal: false) }])))
    }

    private func conceal(_ size: CGSize) {
        let outline = SKShapeNode(rectOf: size, cornerRadius: min(24, size.height * 0.28))
        outline.strokeColor = UIColor.white.withAlphaComponent(0.35)
        outline.lineWidth = 2
        outline.fillColor = chapter.board
        outline.position = center(1)
        outline.zPosition = 2
        addChild(outline)
        let cover = tiles[1]
        coverRest = CGPoint(x: center(0).x + 6, y: center(0).y + 5)
        cover.position = coverRest
        cover.zPosition = 5
        cover.zRotation = -0.08
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        cover.run(.repeatForever(.sequence([.wait(forDuration: 2.5), .rotate(byAngle: 0.1, duration: 0.13), .rotate(byAngle: -0.1, duration: 0.13)])))
    }

    // MARK: Touches, in the page's own coordinates

    func slot(at point: CGPoint) -> Int? { rects.firstIndex { $0.contains(point) } }

    func pulse(_ slot: Int) { pressPulse(tiles[slot]) }

    func canLift(at point: CGPoint) -> Bool {
        concealed && Progress.isOpen(chapter.indices.lowerBound + 1) && rects[0].contains(point)
    }

    func lift(_ dx: CGFloat, _ dy: CGFloat) {
        tiles[1].position = CGPoint(x: coverRest.x + dx, y: coverRest.y + dy)
    }
}

/// The marble dressed for the chapter.
@MainActor
private func chapterMascot(_ chapter: Chapter) -> SKNode {
    let group = SKNode()
    let ball = MarbleNode(radius: 31, skin: .classic)
    ball.zRotation = -0.12
    ball.mood = chapter == .night ? .asleep : chapter == .trust ? .surprised : .happy
    group.addChild(ball)
    func round(_ w: CGFloat, _ h: CGFloat, _ x: CGFloat, _ y: CGFloat, _ color: UIColor, corner: CGFloat? = nil) {
        let part = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: corner ?? min(w, h) / 2)
        part.fillColor = color
        part.strokeColor = .clear
        part.position = CGPoint(x: x, y: y)
        group.addChild(part)
    }
    func symbol(_ name: String, _ size: CGFloat, _ color: UIColor, _ x: CGFloat, _ y: CGFloat, turn: CGFloat = 0) {
        let icon = symbolSprite(name, size: size, color: color)
        icon.position = CGPoint(x: x, y: y)
        icon.zRotation = turn
        group.addChild(icon)
    }
    switch chapter {
    case .kitchen:
        for (x, y, r) in [(-14, 33, 11), (14, 33, 11), (0, 39, 13)] as [(CGFloat, CGFloat, CGFloat)] {
            round(r * 2, r * 2, x, y, .white)
        }
        round(36, 9, 0, 24, UIColor(hex: 0xFFE9C2), corner: 4)
    case .garden:
        symbol("leaf.fill", 24, UIColor(hex: 0x5E9A3E), 7, 36, turn: 0.3)
    case .desk:
        symbol("pencil", 34, UIColor(hex: 0x4C6FA8), 30, 14, turn: 0.2)
    case .bath:
        for (x, y, r) in [(-20, 25, 8), (-6, 32, 10), (10, 30, 9), (22, 21, 6), (3, 41, 6)] as [(CGFloat, CGFloat, CGFloat)] {
            round(r * 2, r * 2, x, y, UIColor(hex: 0xFDFEFF))
        }
    case .night:
        let cap = CGMutablePath()
        cap.move(to: CGPoint(x: -25, y: 17))
        cap.addQuadCurve(to: CGPoint(x: 34, y: 34), control: CGPoint(x: -2, y: 62))
        cap.addQuadCurve(to: CGPoint(x: 23, y: 20), control: CGPoint(x: 22, y: 36))
        cap.addQuadCurve(to: CGPoint(x: -25, y: 17), control: CGPoint(x: 0, y: 32))
        let hat = SKShapeNode(path: cap)
        hat.fillColor = UIColor(hex: 0x8D97E0)
        hat.strokeColor = .clear
        group.addChild(hat)
        round(12, 12, 35, 31, .white)
    case .trust:
        for sign in [-1, 1] as [CGFloat] {
            let horn = CGMutablePath()
            horn.move(to: CGPoint(x: 10 * sign, y: 24))
            horn.addQuadCurve(to: CGPoint(x: 27 * sign, y: 42), control: CGPoint(x: 24 * sign, y: 31))
            horn.addQuadCurve(to: CGPoint(x: 25 * sign, y: 14), control: CGPoint(x: 33 * sign, y: 21))
            let tip = SKShapeNode(path: horn)
            tip.fillColor = UIColor(hex: 0xFFC85A)
            tip.strokeColor = .clear
            tip.zPosition = -1
            group.addChild(tip)
        }
    case .backstage:
        round(52, 7, 0, 25, UIColor(hex: 0x17101A), corner: 3.5)
        round(33, 28, 0, 41, UIColor(hex: 0x17101A), corner: 4)
        round(33, 6, 0, 32, UIColor(hex: 0xE3AE45), corner: 0)
    }
    if !UIAccessibility.isReduceMotionEnabled {
        ball.run(.repeatForever(.sequence([.wait(forDuration: 2.1), .run { [weak ball] in ball?.look(-1, -0.3) }])))
    }
    return group
}
