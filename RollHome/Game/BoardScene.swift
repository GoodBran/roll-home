import SpriteKit

/// One level: a board of blocks, a marble and a hole. Swipe and the marble slides
/// until it hits something; rolling over the hole drops it in.
///
/// Twist levels (see `Twist`) change how the marble responds. That behaviour lives
/// in BoardScene+Twists.swift so this file reads like a normal puzzle game.
final class BoardScene: SKScene {
    let level: Level
    let index: Int

    // Layout
    /// Tiles stretch to fill the board, so they can be slightly taller than wide.
    private(set) var cellSize = CGSize(width: 40, height: 40)
    /// The smaller tile side, for sizing round things (marble, hole) and gaps.
    private(set) var cell: CGFloat = 40
    private(set) var gridRect = CGRect.zero
    private var barBottom: CGFloat = 0
    private(set) var marbleRadius: CGFloat = 14
    let marble = SKNode()
    /// The marble's face and body, inside `marble`.
    var marbleView: MarbleNode?
    /// The hole and its rim, moved as one on runaway levels.
    let holeNode = SKNode()
    private var blockNodes: [Cell: SKNode] = [:]
    private var revealed = Set<Cell>()
    private var statusText: TextNode?
    private var shownTenths = -1
    private(set) var backButton: SKNode?
    private(set) var restartButton: SKNode?
    private var overlay: CompleteOverlay?
    /// Darkness with a hole of light around the marble (dark levels only).
    var darkness: SKSpriteNode?

    // Play state
    enum State { case ready, moving, won }
    var state = State.ready
    var gridPos: Cell
    var holeIndex = 0
    var currentHole: Cell { level.holes[holeIndex] }
    var moves = 0 {
        didSet {
            refreshStatus(force: true)
            statusText?.run(.sequence([.scale(to: 1.15, duration: 0.06), .scale(to: 1, duration: 0.12)]))
        }
    }
    private(set) var elapsed: TimeInterval = 0
    /// When the level was solved: the drop, or the moment a twist was seen through.
    var finishedAt: TimeInterval?
    var playTime: TimeInterval { finishedAt ?? elapsed }
    private var lastTime: TimeInterval?
    private var touchStart: CGPoint?

    // Twist state, used by BoardScene+Twists.swift
    var freePos = CGPoint.zero
    var freeVel = CGVector.zero
    var onGround = false
    var asleep = false
    var hiding = false
    /// The marble is rolling home by itself (shy, snap, patient, facedown, charge, meta).
    var autoSolving = false
    var micDenied = false
    var holdStartedAt: TimeInterval?
    var nextHintAt: TimeInterval = .infinity
    var hintNode: SKNode?
    /// The lag twist: the swipe the marble will act on next time.
    var pendingSwipe: Direction?
    var wasBlowing = false
    var lastKnockAt: TimeInterval = 0
    var touchedOnce = false
    var lastTouchAt: TimeInterval = 0
    var faceDownFor: TimeInterval = 0
    var wentAway = false
    var chargeMeter: SKNode?
    var observers: [NSObjectProtocol] = []
    var squishes = 0
    private var bumps = 0

    init(level: Level, index: Int) {
        self.level = level
        self.index = index
        gridPos = level.start
        super.init(size: .zero)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    var safe: UIEdgeInsets {
        let insets = GameDirector.shared.safeInsets
        return UIEdgeInsets(top: max(insets.top, 40), left: insets.left, bottom: max(insets.bottom, 16), right: insets.right)
    }

    /// Scene position of the centre of a board cell. Works for cells just off the board too.
    func point(_ cell: Cell) -> CGPoint {
        CGPoint(
            x: gridRect.minX + (CGFloat(cell.c) + 0.5) * cellSize.width,
            y: gridRect.maxY - (CGFloat(cell.r) + 0.5) * cellSize.height
        )
    }

    func blockRect(_ cell: Cell) -> CGRect {
        let center = point(cell)
        let gap = self.cell * 0.1
        let width = cellSize.width - gap
        let height = cellSize.height - gap
        return CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
    }

    // MARK: Lifecycle

    override func didMove(to view: SKView) {
        backgroundColor = Palette.background
        anchorPoint = .zero
        addChild(backdrop(size: size))
        buildTopBar()
        buildBoard()
        marble.position = point(level.start)
        marble.zPosition = 20
        addChild(marble)
        let look = MarbleNode(radius: marbleRadius)
        marble.addChild(look)
        marbleView = look
        // The marble drops onto the board a beat after the blocks.
        marble.setScale(0)
        marble.run(.sequence([.wait(forDuration: 0.25), .scale(to: 1.18, duration: 0.14), .scale(to: 0.94, duration: 0.08), .scale(to: 1, duration: 0.08)]))
        showBanner()
        twistDidStart()
    }

    override func willMove(from view: SKView) {
        twistDidEnd()
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = min(currentTime - (lastTime ?? currentTime), 1.0 / 20.0)
        lastTime = currentTime
        elapsed += dt
        guard state != .won else { return }
        twistUpdate(dt)
        updateTrail(dt)
        refreshStatus()
        if elapsed >= nextHintAt {
            showHint()
        }
    }

    // MARK: Building

    /// "Moves 2/3 · 7.4s / 9s". The clock turns red once three stars are out of reach.
    private func refreshStatus(force: Bool = false) {
        let tenths = Int(playTime * 10)
        guard force || tenths != shownTenths else { return }
        shownTenths = tenths
        let clock = String(format: "%.1fs / %.0fs", Double(tenths) / 10, level.goldTime)
        if level.twist.countsMoves {
            statusText?.string = "Moves \(moves)/\(level.movePar)   ·   \(clock)"
        } else {
            statusText?.string = clock
        }
        let late = playTime > level.goldTime || (level.twist.countsMoves && moves > level.movePar)
        let color = late ? Palette.marbleEdge : Palette.faintText
        if statusText?.textColor != color { statusText?.textColor = color }
    }

    private func buildTopBar() {
        let y = size.height - safe.top - 14
        barBottom = size.height - safe.top - 50

        let back = circleButton("chevron.left")
        back.position = CGPoint(x: safe.left + 34, y: y - 8)
        back.zPosition = 41
        addChild(back)
        backButton = back

        let restart = circleButton("arrow.counterclockwise")
        restart.position = CGPoint(x: size.width - safe.right - 34, y: y - 8)
        restart.zPosition = 41
        addChild(restart)
        restartButton = restart

        let title = TextNode("Level \(index + 1)", size: 22, weight: .heavy)
        title.position = CGPoint(x: size.width / 2, y: y)
        title.zPosition = 41
        addChild(title)

        let status = TextNode("", size: 14, weight: .semibold, color: Palette.faintText)
        status.position = CGPoint(x: size.width / 2, y: y - 22)
        status.zPosition = 41
        addChild(status)
        statusText = status
        refreshStatus(force: true)
    }

    /// A big "Level 7" that pops up over the board as the level opens, then floats away.
    private func showBanner() {
        let banner = SKNode()
        banner.position = CGPoint(x: size.width / 2, y: gridRect.midY + 30)
        banner.zPosition = 600
        addChild(banner)
        let plate = SKShapeNode(rectOf: CGSize(width: 210, height: 86), cornerRadius: 28)
        plate.fillColor = Palette.tile.withAlphaComponent(0.94)
        plate.strokeColor = .clear
        banner.addChild(plate)
        let caption = TextNode("LEVEL", size: 13, weight: .heavy, color: Palette.faintText)
        caption.position = CGPoint(x: 0, y: 20)
        banner.addChild(caption)
        let number = TextNode("\(index + 1)", size: 40, weight: .heavy)
        number.position = CGPoint(x: 0, y: -10)
        banner.addChild(number)
        banner.setScale(0.5)
        banner.alpha = 0
        let pop = SKAction.scale(to: 1.06, duration: 0.18)
        pop.timingMode = .easeOut
        let away = SKAction.group([.moveBy(x: 0, y: 40, duration: 0.3), .fadeOut(withDuration: 0.3), .scale(to: 0.8, duration: 0.3)])
        away.timingMode = .easeIn
        banner.run(.sequence([
            .group([.fadeIn(withDuration: 0.15), pop]), .scale(to: 1, duration: 0.08),
            .wait(forDuration: 0.5), away, .removeFromParent(),
        ]))
    }

    private func buildBoard() {
        // A framed board under the top bar. It stops well above the home bar, so swipes
        // near the bottom don't fight the system's home gesture.
        let frame = CGRect(x: 10, y: safe.bottom + 44, width: size.width - 20, height: barBottom - 10 - (safe.bottom + 44))
        let pad: CGFloat = 8
        gridRect = frame.insetBy(dx: pad, dy: pad)
        cellSize = CGSize(width: gridRect.width / CGFloat(level.cols), height: gridRect.height / CGFloat(level.rows))
        cell = min(cellSize.width, cellSize.height)
        marbleRadius = cell * 0.34

        // The board has a little thickness and a lit top edge, like a wooden tray.
        let side = SKShapeNode(rect: frame.offsetBy(dx: 0, dy: -6), cornerRadius: 26)
        side.fillColor = UIColor(hex: 0xD6CBBA)
        side.strokeColor = .clear
        addChild(side)
        let board = SKShapeNode(rect: frame, cornerRadius: 26)
        board.fillColor = Palette.board
        board.strokeColor = .clear
        addChild(board)
        let lit = SKShapeNode(rect: frame.insetBy(dx: 1.5, dy: 1.5), cornerRadius: 24.5)
        lit.fillColor = .clear
        lit.strokeColor = UIColor.white.withAlphaComponent(0.5)
        lit.lineWidth = 2
        addChild(lit)

        decorateBoard()
        if level.twist != .breeze { drawGridDots() }
        buildHole()

        let blocks = level.blocks.sorted { ($0.r, $0.c) < ($1.r, $1.c) }
        for (i, block) in blocks.enumerated() {
            let rect = blockRect(block)
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let local = rect.offsetBy(dx: -center.x, dy: -center.y)
            let radius = cell * 0.2
            let node = SKNode()
            node.position = center
            node.zPosition = 5
            let edge = SKShapeNode(rect: local.offsetBy(dx: 0, dy: -4), cornerRadius: radius)
            edge.fillColor = Palette.blockEdge
            edge.strokeColor = .clear
            node.addChild(edge)
            let face = SKShapeNode(rect: local, cornerRadius: radius)
            face.fillColor = Palette.block
            face.strokeColor = .clear
            node.addChild(face)
            let shine = SKShapeNode(
                rect: CGRect(x: local.minX + radius * 0.6, y: local.maxY - local.height * 0.26, width: local.width - radius * 1.2, height: local.height * 0.16),
                cornerRadius: local.height * 0.08
            )
            shine.fillColor = UIColor.white.withAlphaComponent(0.22)
            shine.strokeColor = .clear
            node.addChild(shine)
            addChild(node)
            blockNodes[block] = node
            // Blocks drop into place one after another when the level opens.
            node.setScale(0.4)
            node.alpha = 0
            node.position.y += 18
            let fall = SKAction.group([.scale(to: 1, duration: 0.26), .moveBy(x: 0, y: -18, duration: 0.26), .fadeIn(withDuration: 0.12)])
            fall.timingMode = .easeOut
            node.run(.sequence([.wait(forDuration: 0.01 * Double(i)), fall]))
        }

        if level.twist == .dark { buildDarkness() }
    }

    /// Faint dots at each open spot, so the grid reads at a glance.
    private func drawGridDots() {
        for r in 0..<level.rows {
            for c in 0..<level.cols {
                let spot = Cell(c: c, r: r)
                guard !level.blocks.contains(spot), !level.holes.contains(spot) else { continue }
                let dot = SKShapeNode(circleOfRadius: max(2, cell * 0.035))
                dot.fillColor = Palette.blockEdge.withAlphaComponent(0.4)
                dot.strokeColor = .clear
                dot.position = point(spot)
                dot.zPosition = 1
                addChild(dot)
            }
        }
    }

    private func buildHole() {
        holeNode.position = point(currentHole)
        // Above the darkness on dark levels, so the goal is the one thing you can see.
        holeNode.zPosition = level.twist == .dark ? 30 : 2
        addChild(holeNode)
        let ring = SKShapeNode(circleOfRadius: cell * 0.41)
        ring.strokeColor = level.twist == .dark ? Palette.star : Palette.holeRim
        ring.fillColor = .clear
        ring.lineWidth = 3
        holeNode.addChild(ring)
        // A slow ripple, so the goal catches the eye without shouting.
        ring.run(.repeatForever(.sequence([
            .group([.scale(to: 1.45, duration: 1.4), .fadeOut(withDuration: 1.4)]),
            .scale(to: 1, duration: 0), .fadeIn(withDuration: 0), .wait(forDuration: 0.9),
        ])))
        let rim = SKShapeNode(circleOfRadius: cell * 0.41)
        rim.fillColor = Palette.holeRim
        rim.strokeColor = .clear
        holeNode.addChild(rim)
        let hole = SKShapeNode(circleOfRadius: cell * 0.35)
        hole.fillColor = Palette.hole
        hole.strokeColor = .clear
        holeNode.addChild(hole)
        let depth = SKShapeNode(circleOfRadius: cell * 0.27)
        depth.fillColor = UIColor(hex: 0x29231F)
        depth.strokeColor = .clear
        depth.position = CGPoint(x: 0, y: -cell * 0.05)
        holeNode.addChild(depth)
        holeNode.setScale(0)
        holeNode.run(.sequence([.wait(forDuration: 0.15), .scale(to: 1.15, duration: 0.16), .scale(to: 1, duration: 0.1)]))
    }

    /// A dark sheet with a soft round window of light that follows the marble.
    private func buildDarkness() {
        let side = max(size.width, size.height) * 2.4
        let light = cell * 1.7
        let image = UIGraphicsImageRenderer(size: CGSize(width: 256, height: 256)).image { context in
            let scale = 256 / side
            let colors = [UIColor(hex: 0x1E1A17, alpha: 0).cgColor, UIColor(hex: 0x1E1A17, alpha: 0.985).cgColor] as CFArray
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.55, 1]) else { return }
            context.cgContext.drawRadialGradient(
                gradient, startCenter: CGPoint(x: 128, y: 128), startRadius: 0,
                endCenter: CGPoint(x: 128, y: 128), endRadius: light * scale,
                options: [.drawsAfterEndLocation]
            )
        }
        let sheet = SKSpriteNode(texture: SKTexture(image: image), size: CGSize(width: side, height: side))
        sheet.zPosition = 25
        sheet.position = point(level.start)
        sheet.alpha = 0
        sheet.run(.sequence([.wait(forDuration: 0.7), .fadeIn(withDuration: 0.6)]))
        addChild(sheet)
        darkness = sheet
    }

    // MARK: Trail

    private var trailClock: TimeInterval = 0

    /// Fading ghosts behind the marble while it moves fast.
    private func updateTrail(_ dt: TimeInterval) {
        trailClock -= dt
        let freeRolling = level.twist == .tilt || level.twist == .breeze
        let fast = state == .moving || (freeRolling && hypot(freeVel.dx, freeVel.dy) > 220)
        guard fast, trailClock <= 0, marble.alpha > 0.9 else { return }
        trailClock = 0.024
        let ghost = SKShapeNode(circleOfRadius: marbleRadius * 0.82)
        ghost.fillColor = Palette.marble.withAlphaComponent(0.2)
        ghost.strokeColor = .clear
        ghost.position = marble.position
        ghost.zPosition = 15
        addChild(ghost)
        ghost.run(.sequence([.group([.scale(to: 0.3, duration: 0.26), .fadeOut(withDuration: 0.26)]), .removeFromParent()]))
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let point = touch.location(in: self)
        touchStart = point
        if overlay == nil, state != .won { twistTouchBegan(point) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let start = touchStart else { return }
        touchStart = nil
        twistTouchEnded()
        let end = touch.location(in: self)
        if let overlay {
            overlay.handleTap(end)
            return
        }
        let dx = end.x - start.x
        let dy = end.y - start.y
        if hypot(dx, dy) < 22 {
            handleTap(end)
            return
        }
        let direction: Direction = abs(dx) > abs(dy) ? (dx > 0 ? .right : .left) : (dy > 0 ? .up : .down)
        handleSwipe(direction)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchStart = nil
        twistTouchEnded()
    }

    private func handleTap(_ point: CGPoint) {
        if let back = backButton, back.hit(point, slop: 18) {
            pressPulse(back)
            Sound.shared.play(.tap)
            GameDirector.shared.showLevelSelect()
        } else if let restart = restartButton, restart.hit(point, slop: 18) {
            pressPulse(restart)
            Sound.shared.play(.tap)
            if twistHandledRestart() { return }
            GameDirector.shared.restart()
        }
    }

    private func handleSwipe(_ direction: Direction) {
        guard state == .ready else { return }
        if twistHandledSwipe(direction) { return }
        slide(direction)
    }

    // MARK: Moving

    /// The cells the marble passes through, in order, ending where it stops.
    /// On wrap levels a cell index may run off the board; `point` places it just outside.
    private func path(from start: Cell, to end: Cell, _ direction: Direction, steps: Int) -> [Cell] {
        var cells: [Cell] = []
        var current = start
        for _ in 0..<steps {
            current = Cell(c: current.c + direction.step.dc, r: current.r + direction.step.dr)
            if level.twist == .wrap {
                current = Cell(c: (current.c + level.cols) % level.cols, r: (current.r + level.rows) % level.rows)
            }
            cells.append(current)
        }
        return cells
    }

    private func stepCount(from start: Cell, to end: Cell, _ direction: Direction) -> Int {
        guard start != end else { return 0 }
        var count = 0
        var current = start
        repeat {
            current = Cell(c: current.c + direction.step.dc, r: current.r + direction.step.dr)
            current = Cell(c: (current.c + level.cols) % level.cols, r: (current.r + level.rows) % level.rows)
            count += 1
        } while current != end && count < level.cols + level.rows
        return count
    }

    /// Slides the marble on the grid. `then` runs when it stops somewhere other than the hole.
    func slide(_ direction: Direction, secondsPerCell: TimeInterval = 0.055, then: (() -> Void)? = nil) {
        let start = gridPos
        let result = level.slide(from: start, direction, holeIndex: holeIndex)
        if result.end == start, !result.intoHole {
            bump(direction)
            return
        }
        moves += 1
        state = .moving
        let steps = level.twist == .wrap
            ? stepCount(from: start, to: result.end, direction)
            : abs(result.end.c - start.c) + abs(result.end.r - start.r)
        let cells = path(from: start, to: result.end, direction, steps: steps)
        gridPos = result.end
        let dx = CGFloat(direction.step.dc)
        let dy = CGFloat(-direction.step.dr)
        let horizontal = direction.step.dc != 0
        let duration = 0.08 + secondsPerCell * Double(steps)
        marbleView?.stretch(horizontal: horizontal)
        marbleView?.look(dx, dy, hold: duration)
        Sound.shared.play(.roll, volume: min(0.35 + 0.08 * Float(steps), 0.85))

        // Fake blocks give themselves away as the marble rolls through them.
        for (i, spot) in cells.enumerated() where level.ghosts.contains(spot) {
            run(.wait(forDuration: 0.08 + secondsPerCell * Double(i))) { [weak self] in self?.revealGhost(spot) }
        }

        let finish = { [weak self] in
            guard let self else { return }
            if result.intoHole {
                self.dropIntoHole()
                return
            }
            Haptics.tap(.light)
            Sound.shared.play(.knock, volume: 0.8)
            self.marbleView?.squash(horizontal: horizontal)
            let contact = CGPoint(x: self.marble.position.x + dx * self.marbleRadius, y: self.marble.position.y + dy * self.marbleRadius)
            dustPuff(at: contact, in: self, toward: dx, dy, size: self.cell)
            // An invisible wall shows its outline once it has been hit.
            let beyond = Cell(c: result.end.c + direction.step.dc, r: result.end.r + direction.step.dr)
            if self.level.invisibleWalls.contains(beyond) { self.revealWall(beyond) }
            self.moveHoleIfRunaway {
                self.state = .ready
                then?()
            }
        }

        if level.twist == .wrap, let wrapAt = cells.indices.first(where: { i in
            let prev = i == 0 ? start : cells[i - 1]
            return abs(cells[i].c - prev.c) > 1 || abs(cells[i].r - prev.r) > 1
        }) {
            // Roll off the edge, come back in at the other side.
            let before = wrapAt == 0 ? start : cells[wrapAt - 1]
            let offEdge = point(Cell(c: before.c + direction.step.dc, r: before.r + direction.step.dr))
            let onEdge = point(Cell(c: cells[wrapAt].c - direction.step.dc, r: cells[wrapAt].r - direction.step.dr))
            let first = secondsPerCell * Double(wrapAt + 1) + 0.04
            let rest = secondsPerCell * Double(steps - wrapAt) + 0.04
            let out = SKAction.group([.move(to: offEdge, duration: first), .sequence([.wait(forDuration: first * 0.6), .fadeOut(withDuration: first * 0.4)])])
            let back = SKAction.move(to: point(result.end), duration: rest)
            back.timingMode = .easeOut
            marble.run(.sequence([out, .move(to: onEdge, duration: 0), .fadeIn(withDuration: 0.05), back]), completion: finish)
        } else {
            let move = SKAction.move(to: point(result.end), duration: duration)
            move.timingMode = .easeOut
            marble.run(move, completion: finish)
        }
    }

    /// On runaway levels the hole hops to its next spot after every move.
    private func moveHoleIfRunaway(then: @escaping () -> Void) {
        let after = level.holeAfterMove(marble: gridPos, holeIndex: holeIndex)
        guard after.index != holeIndex else { then(); return }
        holeIndex = after.index
        let target = point(currentHole)
        let shrink = SKAction.scale(to: 0, duration: 0.12)
        shrink.timingMode = .easeIn
        let grow = SKAction.scale(to: 1.2, duration: 0.14)
        grow.timingMode = .easeOut
        holeNode.run(.sequence([
            shrink, .move(to: target, duration: 0), .run { Sound.shared.play(.pop, volume: 0.55) },
            grow, .scale(to: 1, duration: 0.08),
        ])) { [weak self] in
            if after.caught { self?.dropIntoHole() } else { then() }
        }
    }

    private func revealGhost(_ spot: Cell) {
        guard !revealed.contains(spot), let node = blockNodes[spot] else { return }
        revealed.insert(spot)
        Badges.unlock(.liarLiar)
        node.run(.sequence([
            .group([.fadeAlpha(to: 0.28, duration: 0.15), .scale(to: 1.08, duration: 0.08)]),
            .scale(to: 1, duration: 0.12),
        ]))
        Sound.shared.play(.eep, volume: 0.3)
    }

    private func revealWall(_ spot: Cell) {
        guard !revealed.contains(spot) else { return }
        revealed.insert(spot)
        let rect = blockRect(spot)
        let outline = SKShapeNode(rect: rect, cornerRadius: cell * 0.2)
        outline.fillColor = UIColor.white.withAlphaComponent(0.25)
        outline.strokeColor = Palette.blockEdge
        outline.lineWidth = 2
        outline.zPosition = 4
        outline.alpha = 0
        addChild(outline)
        outline.run(.sequence([.fadeAlpha(to: 1, duration: 0.08), .fadeAlpha(to: 0.55, duration: 0.5)]))
    }

    /// A tiny nudge when the marble is already against a wall.
    private func bump(_ direction: Direction) {
        let dx = CGFloat(direction.step.dc) * 5
        let dy = CGFloat(-direction.step.dr) * 5
        marble.run(.sequence([.moveBy(x: dx, y: dy, duration: 0.05), .moveBy(x: -dx, y: -dy, duration: 0.08)]))
        marbleView?.look(CGFloat(direction.step.dc), CGFloat(-direction.step.dr))
        marbleView?.squash(horizontal: direction.step.dc != 0)
        Sound.shared.play(.knock, volume: 0.35)
        Haptics.tap(.soft)
        bumps += 1
        if bumps >= 15 { Badges.unlock(.wrongWay) }
        let beyond = Cell(c: gridPos.c + direction.step.dc, r: gridPos.r + direction.step.dr)
        if level.invisibleWalls.contains(beyond) { revealWall(beyond) }
    }

    /// The marble spirals down into the hole.
    func dropIntoHole() {
        guard state != .won else { return }
        state = .won
        if finishedAt == nil { finishedAt = elapsed }
        refreshStatus(force: true)
        hintNode?.removeFromParent()
        Haptics.tap(.medium)
        marbleView?.mood = .happy
        Sound.shared.play(.plunk)
        let center = point(currentHole)
        holeNode.removeAllActions()
        holeNode.run(.sequence([.wait(forDuration: 0.2), .scale(to: 1.2, duration: 0.08), .scale(to: 1, duration: 0.14)]))
        let settle = SKAction.move(to: center, duration: 0.14)
        settle.timingMode = .easeOut
        let swirl = SKAction.group([
            .rotate(byAngle: .pi * 3, duration: 0.4),
            .scale(to: 0.1, duration: 0.4),
            .fadeAlpha(to: 0, duration: 0.4),
        ])
        swirl.timingMode = .easeIn
        marble.run(.sequence([settle, swirl, .run { [weak self] in self?.ringBurst(at: center) }, .wait(forDuration: 0.35), .run { [weak self] in self?.levelComplete() }]))
    }

    private func ringBurst(at center: CGPoint) {
        for i in 0..<2 {
            let ring = SKShapeNode(circleOfRadius: cell * 0.4)
            ring.strokeColor = i == 0 ? Palette.star : Palette.marble
            ring.lineWidth = 3
            ring.fillColor = .clear
            ring.position = center
            ring.zPosition = 31
            addChild(ring)
            ring.run(.sequence([
                .wait(forDuration: Double(i) * 0.08),
                .group([.scale(to: 2.4, duration: 0.45), .fadeOut(withDuration: 0.45)]),
                .removeFromParent(),
            ]))
        }
    }

    private func levelComplete() {
        twistDidEnd()
        let stars = level.stars(moves: moves, seconds: playTime)
        Progress.record(number: index + 1, stars: stars)
        Badges.levelFinished(level, number: index + 1, playTime: playTime)
        Haptics.success()
        Sound.shared.play(.win, volume: 0.8)
        let card = CompleteOverlay(sceneSize: size, levelNumber: index + 1, stars: stars, seconds: playTime, moves: level.twist.countsMoves ? moves : nil)
        card.zPosition = 1000
        addChild(card)
        overlay = card
    }
}

/// The "Level complete" card: confetti, stars that chime in one by one, and a Next button.
final class CompleteOverlay: SKNode {
    private let nextButton: SKNode
    private let levelsButton: SKNode

    init(sceneSize: CGSize, levelNumber: Int, stars: Int, seconds: TimeInterval, moves: Int?) {
        nextButton = makeButton("Next")
        levelsButton = TextNode("Levels", size: 17, weight: .bold, color: Palette.faintText)
        super.init()

        let center = CGPoint(x: sceneSize.width / 2, y: sceneSize.height / 2)
        let dim = SKSpriteNode(color: UIColor(hex: 0x3B342E).withAlphaComponent(0.28), size: sceneSize)
        dim.anchorPoint = .zero
        addChild(dim)
        if stars == 3 { confetti(in: self, size: sceneSize) }

        // Everything on the card lives in one node, so the card can spring in as a whole.
        let card = SKNode()
        card.position = center
        card.zPosition = 10
        addChild(card)
        let lip = SKShapeNode(rectOf: CGSize(width: 304, height: 330), cornerRadius: 30)
        lip.fillColor = UIColor(hex: 0xDCD2C3)
        lip.strokeColor = .clear
        lip.position = CGPoint(x: 0, y: -7)
        card.addChild(lip)
        let face = SKShapeNode(rectOf: CGSize(width: 304, height: 330), cornerRadius: 30)
        face.fillColor = Palette.tile
        face.strokeColor = .clear
        card.addChild(face)

        let caption = TextNode("Level \(levelNumber)", size: 16, weight: .bold, color: Palette.faintText)
        caption.position = CGPoint(x: 0, y: 122)
        card.addChild(caption)
        let words = ["Complete", "Complete", "Nice!", "Perfect!"]
        let title = TextNode(words[min(max(stars, 0), 3)], size: 34, weight: .heavy)
        title.position = CGPoint(x: 0, y: 88)
        card.addChild(title)

        for i in 0..<3 {
            let spot = CGPoint(x: CGFloat(i - 1) * 62, y: i == 1 ? 26 : 16)
            let empty = starNode(radius: i == 1 ? 28 : 22, filled: false)
            empty.position = spot
            card.addChild(empty)
            guard i < stars else { continue }
            let star = starNode(radius: i == 1 ? 28 : 22, filled: true)
            star.position = spot
            star.setScale(0)
            star.zRotation = -0.6
            card.addChild(star)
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

        // How it went: the time, and the moves where they count.
        let summary = moves.map { String(format: "%d move%@  ·  %.1fs", $0, $0 == 1 ? "" : "s", seconds) } ?? String(format: "%.1fs", seconds)
        let stats = TextNode(summary, size: 15, weight: .bold, color: Palette.faintText)
        stats.position = CGPoint(x: 0, y: -22)
        card.addChild(stats)

        nextButton.position = CGPoint(x: 0, y: -72)
        card.addChild(nextButton)
        nextButton.run(.repeatForever(.sequence([
            .wait(forDuration: 1.6), .scale(to: 1.05, duration: 0.18), .scale(to: 1, duration: 0.18),
        ])))
        levelsButton.position = CGPoint(x: 0, y: -128)
        card.addChild(levelsButton)

        dim.alpha = 0
        dim.run(.fadeIn(withDuration: 0.2))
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
        let local = convert(point, to: nextButton.parent ?? self)
        if nextButton.hit(local) {
            pressPulse(nextButton)
            Sound.shared.play(.tap)
            GameDirector.shared.next()
        } else if levelsButton.hit(local, slop: 16) {
            Sound.shared.play(.tap)
            GameDirector.shared.showLevelSelect()
        }
    }
}
