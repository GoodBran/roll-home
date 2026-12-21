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
    /// The board's outline, a little bigger than the grid.
    private(set) var boardFrame = CGRect.zero
    private var barBottom: CGFloat = 0
    private(set) var marbleRadius: CGFloat = 14
    /// Everything on the board: tiles, blocks, the hole and the marble. It turns as one on
    /// the sideways level. `point(_:)` gives positions in this layer.
    let boardLayer = SKNode()
    /// The marble the next swipe moves. On twins levels the two marbles swap places in here.
    private(set) var marble = SKNode()
    /// The marble's face and body, inside `marble`.
    private(set) var marbleView: MarbleNode?
    /// The die, on dice levels, inside `marble`.
    var dieView: DieNode?
    /// The other marble on twins levels.
    private(set) var twinNode: SKNode?
    private(set) var twinView: MarbleNode?
    /// The hole and its rim, moved as one on runaway levels.
    let holeNode = SKNode()
    /// The hole painted on a peel level's sticker.
    var paintedHoleNode: SKNode?
    /// The curled corner of a peel level's sticker.
    var curlNode: SKNode?
    /// The dashed crease across a fold level's board.
    var creaseNode: SKNode?
    /// Fold levels draw the board as two halves: top, then bottom.
    var halfBoards: [SKNode] = []
    var blockNodes: [Cell: SKNode] = [:]
    var shadowNodes: [Cell: SKNode] = [:]
    var pillowNodes: [Cell: SKNode] = [:]
    var arrowNodes: [Cell: SKNode] = [:]
    var dotNodes: [Cell: SKNode] = [:]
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
    var play: PlayState
    var gridPos: Cell {
        get { play.marble }
        set { play.marble = newValue }
    }
    var holeIndex: Int { play.hole }
    var currentHole: Cell { level.holeCell(play) ?? level.hole }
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
    /// The current touch was used by a gesture (a pinch or a peel), not a swipe.
    var touchUsed = false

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
    /// Fold levels: the finger spread when a pinch began.
    var pinchStart: CGFloat?
    /// Peel levels: where a drag from the curled corner began.
    var peelStart: CGPoint?
    /// Sideways level: the angle the board is turned to, and how long the phone has agreed.
    var boardAngle: CGFloat = 0
    var angleVotes: (angle: CGFloat, since: TimeInterval) = (0, 0)

    init(level: Level, index: Int) {
        self.level = level
        self.index = index
        play = level.initialState
        super.init(size: .zero)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    var safe: UIEdgeInsets {
        let insets = GameDirector.shared.safeInsets
        return UIEdgeInsets(top: max(insets.top, 40), left: insets.left, bottom: max(insets.bottom, 16), right: insets.right)
    }

    /// Board-layer position of the centre of a board cell. Works for cells just off the board too.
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
        Chapter.current = chapter
        backgroundColor = chapter.backBottom
        anchorPoint = .zero
        addChild(chapterBackdrop(chapter, size: size))
        addChild(boardLayer)
        buildTopBar()
        buildBoard()
        buildMarbles()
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
        let color = late ? Palette.marbleEdge : statusInk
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

        let title = TextNode("Level \(index + 1)", size: 22, weight: .heavy, color: titleInk)
        title.position = CGPoint(x: size.width / 2, y: y)
        title.zPosition = 41
        addChild(title)

        let status = TextNode("", size: 14, weight: .semibold, color: statusInk)
        status.position = CGPoint(x: size.width / 2, y: y - 22)
        status.zPosition = 41
        addChild(status)
        statusText = status
        refreshStatus(force: true)
    }

    /// A big "Level 7" that pops up over the board as the level opens, then floats away.
    private func showBanner() {
        let banner = SKNode()
        banner.position = CGPoint(x: size.width / 2, y: (barBottom + safe.bottom) / 2 + 30)
        banner.zPosition = 600
        addChild(banner)
        let plate = SKShapeNode(rectOf: CGSize(width: 210, height: 86), cornerRadius: 28)
        plate.fillColor = Palette.tile.withAlphaComponent(0.94)
        plate.strokeColor = .clear
        banner.addChild(plate)
        let caption = TextNode(chapter.name.uppercased(), size: 13, weight: .heavy, color: Palette.faintText)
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

    /// A tray: a thick side, a face and a lit edge.
    private func boardSurface(_ rect: CGRect, corners: UIRectCorner = .allCorners) -> SKNode {
        let node = SKNode()
        func shape(_ r: CGRect, _ radius: CGFloat) -> CGPath {
            UIBezierPath(roundedRect: r, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius)).cgPath
        }
        let side = SKShapeNode(path: shape(rect.offsetBy(dx: 0, dy: -6), 26))
        side.fillColor = Palette.boardSide
        side.strokeColor = .clear
        node.addChild(side)
        let face = SKShapeNode(path: shape(rect, 26))
        face.fillColor = Palette.board
        face.strokeColor = .clear
        node.addChild(face)
        let lit = SKShapeNode(path: shape(rect.insetBy(dx: 1.5, dy: 1.5), 24.5))
        lit.fillColor = .clear
        lit.strokeColor = UIColor.white.withAlphaComponent(0.5)
        lit.lineWidth = 2
        node.addChild(lit)
        return node
    }

    private func buildBoard() {
        // A framed board under the top bar. It stops well above the home bar, so swipes
        // near the bottom don't fight the system's home gesture.
        let space = CGRect(x: 10, y: safe.bottom + 44, width: size.width - 20, height: barBottom - 10 - (safe.bottom + 44))
        var pad: CGFloat = 8
        if level.twist == .bigscreen {
            // Square tiles sized so six columns fill the screen. The rest runs off the right edge.
            let side = (space.width - 2 * pad) / 6
            let height = side * CGFloat(level.rows)
            gridRect = CGRect(x: space.minX + pad, y: space.midY - height / 2, width: side * CGFloat(level.cols), height: height)
            boardFrame = gridRect.insetBy(dx: -pad, dy: -pad)
        } else {
            // Square tiles, as big as fit (up to a comfortable size). The board sits a little
            // below the middle of the space, nearer the thumb.
            let cols = CGFloat(level.cols), rows = CGFloat(level.rows)
            var side = min((space.width - 2 * pad) / cols, (space.height - 2 * pad) / rows, 76)
            pad = max(8, side * 0.16)
            side = min(side, (space.width - 2 * pad) / cols, (space.height - 2 * pad) / rows)
            let width = side * cols, height = side * rows
            let spare = space.height - 2 * pad - height
            gridRect = CGRect(x: space.midX - width / 2, y: space.minY + pad + spare * 0.42, width: width, height: height)
            boardFrame = gridRect.insetBy(dx: -pad, dy: -pad)
        }
        cellSize = CGSize(width: gridRect.width / CGFloat(level.cols), height: gridRect.height / CGFloat(level.rows))
        cell = min(cellSize.width, cellSize.height)
        marbleRadius = cell * 0.34

        if level.twist == .fold {
            // Two halves that happen to meet in the middle, with a faint crease.
            let mid = gridRect.midY
            let top = CGRect(x: boardFrame.minX, y: mid, width: boardFrame.width, height: boardFrame.maxY - mid)
            let bottom = CGRect(x: boardFrame.minX, y: boardFrame.minY, width: boardFrame.width, height: mid - boardFrame.minY)
            // UIBezierPath names corners in UIKit's y-down space, so in SpriteKit's y-up
            // space ".bottom" corners land on top. Round the outer edges, keep the crease square.
            for (rect, corners) in [(top, UIRectCorner([.bottomLeft, .bottomRight])), (bottom, UIRectCorner([.topLeft, .topRight]))] {
                let half = boardSurface(rect, corners: corners)
                boardLayer.addChild(half)
                halfBoards.append(half)
            }
            let path = CGMutablePath()
            path.move(to: CGPoint(x: boardFrame.minX + 6, y: mid))
            path.addLine(to: CGPoint(x: boardFrame.maxX - 6, y: mid))
            let crease = SKShapeNode(path: path.copy(dashingWithPhase: 0, lengths: [7, 6]))
            crease.strokeColor = Palette.blockEdge.withAlphaComponent(0.45)
            crease.lineWidth = 1.5
            crease.zPosition = 1
            boardLayer.addChild(crease)
            creaseNode = crease
        } else {
            boardLayer.addChild(shapedSurface(margin: boardFrame.maxX - gridRect.maxX))
        }

        decorateBoard()
        if level.twist != .breeze { drawGridDots() }
        buildHole()
        if let painted = level.paintedHole {
            let node = holeLook(dark: false)
            node.position = point(painted)
            node.zPosition = 2
            boardLayer.addChild(node)
            paintedHoleNode = node
            popIn(node, after: 0.15)
        }

        // Touching blocks join into walls, except where blocks have to act alone: ghosts that
        // fade, blocks floating off their shadows, and blocks carried by a fold.
        var blocks = level.blocks.sorted { ($0.r, $0.c) < ($1.r, $1.c) }
        if ![.liar, .shadow, .fold].contains(level.twist) {
            for (i, wall) in buildWalls(level.blocks).enumerated() {
                boardLayer.addChild(wall.node)
                for spot in wall.cells { blockNodes[spot] = wall.node }
                dropIn(wall.node, order: i)
            }
            blocks = []
        }
        for (i, block) in blocks.enumerated() {
            let rect = blockRect(block)
            var center = CGPoint(x: rect.midX, y: rect.midY)
            if level.twist == .shadow {
                // The shadow is where the block really is. The block floats a cell up and left.
                let shade = SKShapeNode(rect: rect.offsetBy(dx: -center.x, dy: -center.y), cornerRadius: cell * 0.2)
                shade.fillColor = UIColor(hex: 0x3B342E, alpha: 0.16)
                shade.strokeColor = .clear
                shade.position = center
                shade.zPosition = 3
                boardLayer.addChild(shade)
                shadowNodes[block] = shade
                center = CGPoint(x: center.x - cellSize.width, y: center.y + cellSize.height)
            }
            let local = rect.offsetBy(dx: -rect.midX, dy: -rect.midY)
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
            boardLayer.addChild(node)
            blockNodes[block] = node
            dropIn(node, order: i)
        }
        for (i, spot) in level.pillows.sorted(by: { ($0.r, $0.c) < ($1.r, $1.c) }).enumerated() {
            let node = pillowNode(size: CGSize(width: cellSize.width - cell * 0.08, height: cellSize.height - cell * 0.08))
            node.position = point(spot)
            node.zPosition = 5
            node.zRotation = i % 2 == 0 ? 0.05 : -0.04
            boardLayer.addChild(node)
            pillowNodes[spot] = node
            dropIn(node, order: level.blocks.count + i)
        }
        for (spot, direction) in level.arrows {
            let node = arrowTile(size: cellSize, pointing: direction)
            node.position = point(spot)
            node.zPosition = 1.5
            boardLayer.addChild(node)
            arrowNodes[spot] = node
            popIn(node, after: 0.2)
        }
        if level.twist == .peel { buildCurl() }
        if level.twist == .dark { buildDarkness() }
    }

    /// Blocks drop into place one after another when the level opens.
    private func dropIn(_ node: SKNode, order: Int) {
        node.setScale(0.4)
        node.alpha = 0
        node.position.y += 18
        let fall = SKAction.group([.scale(to: 1, duration: 0.26), .moveBy(x: 0, y: -18, duration: 0.26), .fadeIn(withDuration: 0.12)])
        fall.timingMode = .easeOut
        node.run(.sequence([.wait(forDuration: 0.01 * Double(order)), fall]))
    }

    private func popIn(_ node: SKNode, after delay: TimeInterval) {
        node.setScale(0)
        node.run(.sequence([.wait(forDuration: delay), .scale(to: 1.15, duration: 0.16), .scale(to: 1, duration: 0.1)]))
    }

    /// A faint mark at each open spot (the chapter's tiles, grass or dots), so the grid reads at a glance.
    private func drawGridDots() {
        for r in 0..<level.rows {
            for c in 0..<level.cols {
                let spot = Cell(c: c, r: r)
                guard level.inBounds(spot), !level.blocks.contains(spot), !level.holes.contains(spot), !level.pillows.contains(spot),
                      level.arrows[spot] == nil, spot != level.paintedHole else { continue }
                let mark = floorMark(spot)
                mark.zPosition = 1
                boardLayer.addChild(mark)
                dotNodes[spot] = mark
            }
        }
    }

    /// A hole: rim, pit and a slow ripple.
    private func holeLook(dark: Bool) -> SKNode {
        let node = SKNode()
        let ring = SKShapeNode(circleOfRadius: cell * 0.41)
        ring.strokeColor = dark ? Palette.star : Palette.holeRim
        ring.fillColor = .clear
        ring.lineWidth = 3
        node.addChild(ring)
        // A slow ripple, so the goal catches the eye without shouting.
        ring.run(.repeatForever(.sequence([
            .group([.scale(to: 1.45, duration: 1.4), .fadeOut(withDuration: 1.4)]),
            .scale(to: 1, duration: 0), .fadeIn(withDuration: 0), .wait(forDuration: 0.9),
        ])))
        let rim = SKShapeNode(circleOfRadius: cell * 0.41)
        rim.fillColor = Palette.holeRim
        rim.strokeColor = .clear
        node.addChild(rim)
        let hole = SKShapeNode(circleOfRadius: cell * 0.35)
        hole.fillColor = Palette.hole
        hole.strokeColor = .clear
        node.addChild(hole)
        let depth = SKShapeNode(circleOfRadius: cell * 0.27)
        depth.fillColor = UIColor(hex: 0x29231F)
        depth.strokeColor = .clear
        depth.position = CGPoint(x: 0, y: -cell * 0.05)
        node.addChild(depth)
        if !dark, let trim = holeTrim() { node.addChild(trim) }
        return node
    }

    private func buildHole() {
        holeNode.position = point(currentHole)
        // Above the darkness on dark levels, so the goal is the one thing you can see.
        holeNode.zPosition = level.twist == .dark ? 30 : 2
        boardLayer.addChild(holeNode)
        if level.twist == .whoshome {
            // The goal looks exactly like the marble, minus the eyes.
            let ball = MarbleNode(radius: marbleRadius, faceless: true)
            ball.name = "goal"
            holeNode.addChild(ball)
        } else {
            holeNode.addChild(holeLook(dark: level.twist == .dark))
        }
        if level.twist == .dice {
            // Six faint pips pressed into the rim: the only clue.
            for k in 0..<6 {
                let angle = CGFloat(k) / 6 * .pi * 2 + .pi / 6
                let pip = SKShapeNode(circleOfRadius: max(1.5, cell * 0.028))
                pip.fillColor = Palette.blockEdge
                pip.strokeColor = .clear
                pip.position = CGPoint(x: cos(angle) * cell * 0.38, y: sin(angle) * cell * 0.38)
                holeNode.addChild(pip)
            }
        }
        if level.twist == .peel {
            // Under the sticker until it comes off.
            holeNode.isHidden = true
        } else {
            popIn(holeNode, after: 0.15)
        }
    }

    private func buildMarbles() {
        if level.twist == .dice {
            let die = DieNode(side: cell * 0.7, top: play.die?.top ?? 1)
            marble.addChild(die)
            dieView = die
        } else {
            let look = MarbleNode(radius: marbleRadius, asHole: level.twist == .whoshome)
            marble.addChild(look)
            marbleView = look
        }
        marble.position = point(level.start)
        marble.zPosition = 20
        boardLayer.addChild(marble)
        // The marble drops onto the board a beat after the blocks.
        marble.setScale(0)
        marble.run(.sequence([.wait(forDuration: 0.25), .scale(to: 1.18, duration: 0.14), .scale(to: 0.94, duration: 0.08), .scale(to: 1, duration: 0.08)]))

        if let start = level.twinStart {
            let node = SKNode()
            let look = MarbleNode(radius: marbleRadius)
            node.addChild(look)
            node.position = point(start)
            node.zPosition = 20
            boardLayer.addChild(node)
            twinNode = node
            twinView = look
            node.setScale(0)
            node.run(.sequence([.wait(forDuration: 0.32), .scale(to: 1.18, duration: 0.14), .scale(to: 1, duration: 0.1)]))
        }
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
        boardLayer.addChild(sheet)
        darkness = sheet
    }

    // MARK: Trail

    private var trailClock: TimeInterval = 0

    /// Fading ghosts behind the marble while it moves fast.
    private func updateTrail(_ dt: TimeInterval) {
        trailClock -= dt
        let freeRolling = level.twist == .tilt || level.twist == .breeze
        let fast = state == .moving || (freeRolling && hypot(freeVel.dx, freeVel.dy) > 220)
        guard fast, trailClock <= 0, marble.alpha > 0.9, level.twist != .dice else { return }
        trailClock = 0.024
        let ghost = SKShapeNode(circleOfRadius: marbleRadius * 0.82)
        let tone = level.twist == .whoshome ? Palette.hole : MarbleSkin.current.colors.body
        ghost.fillColor = tone.withAlphaComponent(0.2)
        ghost.strokeColor = .clear
        ghost.position = marble.position
        ghost.zPosition = 15
        boardLayer.addChild(ghost)
        ghost.run(.sequence([.group([.scale(to: 0.3, duration: 0.26), .fadeOut(withDuration: 0.26)]), .removeFromParent()]))
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let point = touch.location(in: self)
        if (event?.allTouches?.count ?? 1) >= 2 {
            gestureTouchesBegan(event?.allTouches ?? touches)
            return
        }
        touchStart = point
        touchUsed = false
        if overlay == nil, state != .won {
            gestureTouchBegan(point)
            twistTouchBegan(point)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard overlay == nil, state != .won else { return }
        gestureTouchesMoved(event?.allTouches ?? touches)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let stillDown = event?.allTouches?.filter { $0.phase != .ended && $0.phase != .cancelled }.count ?? 0
        if stillDown == 0 { pinchStart = nil }
        guard let touch = touches.first, let start = touchStart else { return }
        touchStart = nil
        peelStart = nil
        twistTouchEnded()
        let end = touch.location(in: self)
        if let overlay {
            overlay.handleTap(end)
            return
        }
        guard !touchUsed else { return }
        let dx = end.x - start.x
        let dy = end.y - start.y
        if hypot(dx, dy) < 22 {
            handleTap(end)
            return
        }
        // A turned board turns the swipe with it.
        let angle = -boardLayer.zRotation
        let bx = dx * cos(angle) - dy * sin(angle)
        let by = dx * sin(angle) + dy * cos(angle)
        let direction: Direction = abs(bx) > abs(by) ? (bx > 0 ? .right : .left) : (by > 0 ? .up : .down)
        handleSwipe(direction)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchStart = nil
        peelStart = nil
        pinchStart = nil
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

    /// Slides the marble on the grid. `then` runs when it stops somewhere other than the hole.
    func slide(_ direction: Direction, secondsPerCell: TimeInterval = 0.055, then: (() -> Void)? = nil) {
        let before = play
        guard let result = level.move(before, direction), let end = result.route.last else {
            bump(direction)
            return
        }
        moves += 1
        state = .moving
        play = result.state
        let route = result.route
        let start = before.marble
        let steps = route.count
        let duration = 0.08 + secondsPerCell * Double(steps)
        // Which way it is heading at the end, for the squash and the dust.
        let last = steps >= 2 ? route[steps - 2] : start
        var finalDirection = direction
        if level.twist != .wrap, let heading = Direction.allCases.first(where: { $0.step.dc == end.c - last.c && $0.step.dr == end.r - last.r }) {
            finalDirection = heading
        }
        marbleView?.stretch(horizontal: direction.step.dc != 0)
        marbleView?.look(CGFloat(direction.step.dc), CGFloat(-direction.step.dr), hold: duration)
        Sound.shared.play(.roll, volume: min(0.35 + 0.08 * Float(steps), 0.85))

        // Fake blocks give themselves away as the marble rolls through them; painted holes wobble.
        for (i, spot) in route.enumerated() {
            let at = 0.08 + secondsPerCell * Double(i)
            if level.ghosts.contains(spot) {
                run(.wait(forDuration: at)) { [weak self] in self?.revealGhost(spot) }
            }
            if spot == level.paintedHole, !play.peeled {
                run(.wait(forDuration: at)) { [weak self] in self?.rollOverPaint() }
            }
        }

        let finish = { [weak self] in
            guard let self else { return }
            if result.rolledIn {
                self.dropIntoHole()
                return
            }
            let horizontal = finalDirection.step.dc != 0
            let dx = CGFloat(finalDirection.step.dc)
            let dy = CGFloat(-finalDirection.step.dr)
            if self.level.twist == .dice {
                Sound.shared.play(.knock, volume: 0.6)
                if end == self.level.holeCell(before) { self.dieView?.rattle() }
            } else {
                Haptics.tap(.light)
                Sound.shared.play(.knock, volume: 0.8)
                self.marbleView?.squash(horizontal: horizontal)
                let contact = CGPoint(x: self.marble.position.x + dx * self.marbleRadius, y: self.marble.position.y + dy * self.marbleRadius)
                dustPuff(at: contact, in: self.boardLayer, toward: dx, dy, size: self.cell)
            }
            // An invisible wall shows its outline once it has been hit; a shadow darkens.
            let beyond = Cell(c: end.c + finalDirection.step.dc, r: end.r + finalDirection.step.dr)
            if self.level.invisibleWalls.contains(beyond) { self.revealWall(beyond) }
            self.flashShadow(beyond)
            if self.level.twist == .twins { self.swapTwins() }
            self.moveHoleIfRunaway(from: before.hole, caught: result.caught) {
                self.state = .ready
                then?()
            }
        }

        if level.twist == .dice {
            dieView?.tumble(direction, to: play.die?.top ?? 1, duration: 0.2)
            let move = SKAction.move(to: point(end), duration: 0.2)
            move.timingMode = .easeInEaseOut
            marble.run(move, completion: finish)
            return
        }

        if level.twist == .wrap, let wrapAt = route.indices.first(where: { i in
            let prev = i == 0 ? start : route[i - 1]
            return abs(route[i].c - prev.c) > 1 || abs(route[i].r - prev.r) > 1
        }) {
            // Roll off the edge, come back in at the other side.
            let before = wrapAt == 0 ? start : route[wrapAt - 1]
            let offEdge = point(Cell(c: before.c + direction.step.dc, r: before.r + direction.step.dr))
            let onEdge = point(Cell(c: route[wrapAt].c - direction.step.dc, r: route[wrapAt].r - direction.step.dr))
            let first = secondsPerCell * Double(wrapAt + 1) + 0.04
            let rest = secondsPerCell * Double(steps - wrapAt) + 0.04
            let out = SKAction.group([.move(to: offEdge, duration: first), .sequence([.wait(forDuration: first * 0.6), .fadeOut(withDuration: first * 0.4)])])
            let back = SKAction.move(to: point(end), duration: rest)
            back.timingMode = .easeOut
            marble.run(.sequence([out, .move(to: onEdge, duration: 0), .fadeIn(withDuration: 0.05), back]), completion: finish)
            return
        }

        marble.run(.sequence(routeActions(from: start, route: route, swipe: direction, secondsPerCell: secondsPerCell)), completion: finish)
    }

    /// Straight runs between turns. A pillow bounce or an arrow turn plays its little effect
    /// as the marble gets there.
    private func routeActions(from start: Cell, route: [Cell], swipe: Direction, secondsPerCell: TimeInterval) -> [SKAction] {
        var actions: [SKAction] = []
        var previous = start
        var heading = (dc: swipe.step.dc, dr: swipe.step.dr)
        var runCells = 0
        var runEnd = start
        var first = true

        func flush(last: Bool) {
            guard runCells > 0 else { return }
            let move = SKAction.move(to: point(runEnd), duration: secondsPerCell * Double(runCells) + (first ? 0.06 : 0))
            move.timingMode = last ? .easeOut : (first ? .easeIn : .linear)
            actions.append(move)
            first = false
            runCells = 0
        }

        for spot in route {
            let step = (dc: spot.c - previous.c, dr: spot.r - previous.r)
            if step != heading {
                flush(last: false)
                let bounced = step.dc == -heading.dc && step.dr == -heading.dr
                let at = previous
                let into = Cell(c: at.c + heading.dc, r: at.r + heading.dr)
                let push = (dx: CGFloat(heading.dc), dy: CGFloat(-heading.dr))
                actions.append(.run { [weak self] in
                    if bounced { self?.pillowBounce(into, dx: push.dx, dy: push.dy) } else { self?.arrowTurn(at) }
                })
                if bounced {
                    // A little press into the pillow before springing back.
                    let nudge = SKAction.moveBy(x: push.dx * cell * 0.22, y: push.dy * cell * 0.22, duration: 0.06)
                    actions.append(.sequence([nudge, nudge.reversed()]))
                }
                heading = step
            }
            runCells += 1
            runEnd = spot
            previous = spot
        }
        flush(last: true)
        return actions
    }

    private func pillowBounce(_ spot: Cell, dx: CGFloat, dy: CGFloat) {
        Sound.shared.play(.boing, volume: 0.55)
        Haptics.tap(.soft)
        marbleView?.squash(horizontal: dx != 0)
        guard let pillow = pillowNodes[spot] else { return }
        let squash: SKAction = dx != 0 ? .scaleX(to: 0.78, y: 1.1, duration: 0.07) : .scaleX(to: 1.1, y: 0.78, duration: 0.07)
        let back = SKAction.scale(to: 1, duration: 0.3)
        back.timingMode = .easeOut
        pillow.run(.sequence([squash, back]))
    }

    private func arrowTurn(_ spot: Cell) {
        Sound.shared.play(.whoosh, volume: 0.35)
        Haptics.tap(.light)
        arrowNodes[spot]?.run(.sequence([.scale(to: 1.2, duration: 0.06), .scale(to: 1, duration: 0.16)]))
    }

    /// Rolling over a painted hole: a hollow tok, and the paint wobbles.
    private func rollOverPaint() {
        Sound.shared.play(.knock, volume: 0.3)
        paintedHoleNode?.run(.sequence([.scaleX(to: 1.15, y: 0.88, duration: 0.06), .scale(to: 1, duration: 0.14)]))
    }

    /// Twins: the one that just moved wakes up and the other dozes off.
    private func swapTwins() {
        guard let other = twinNode, let otherView = twinView else { return }
        let moved = marble
        let movedView = marbleView
        marble = other
        marbleView = otherView
        twinNode = moved
        twinView = movedView
        movedView?.mood = .awake
        movedView?.look(0, -1, hold: 0.6)
        marbleView?.mood = .asleep
    }

    /// On runaway levels the hole hops to its next spot after every move.
    private func moveHoleIfRunaway(from previous: Int, caught: Bool, then: @escaping () -> Void) {
        guard play.hole != previous else { then(); return }
        let target = point(currentHole)
        let shrink = SKAction.scale(to: 0, duration: 0.12)
        shrink.timingMode = .easeIn
        let grow = SKAction.scale(to: 1.2, duration: 0.14)
        grow.timingMode = .easeOut
        holeNode.run(.sequence([
            shrink, .move(to: target, duration: 0), .run { Sound.shared.play(.pop, volume: 0.55) },
            grow, .scale(to: 1, duration: 0.08),
        ])) { [weak self] in
            if caught { self?.dropIntoHole() } else { then() }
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
        boardLayer.addChild(outline)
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

    /// The marble spirals down into the hole. On the "who's home" level the hole slides
    /// under the still marble instead, and the marble drops.
    func dropIntoHole() {
        guard state != .won else { return }
        state = .won
        if finishedAt == nil { finishedAt = elapsed }
        refreshStatus(force: true)
        hintNode?.removeFromParent()
        Haptics.tap(.medium)
        marbleView?.mood = .happy
        twinView?.mood = .happy
        Sound.shared.play(.plunk)
        let center = point(currentHole)
        let settle = SKAction.move(to: center, duration: 0.14)
        settle.timingMode = .easeOut
        let swirl = SKAction.group([
            .rotate(byAngle: .pi * 3, duration: 0.4),
            .scale(to: 0.1, duration: 0.4),
            .fadeAlpha(to: 0, duration: 0.4),
        ])
        swirl.timingMode = .easeIn
        let finale = SKAction.sequence([.run { [weak self] in self?.ringBurst(at: center) }, .wait(forDuration: 0.35), .run { [weak self] in self?.levelComplete() }])

        if level.twist == .whoshome, let goal = holeNode.childNode(withName: "goal") {
            marble.run(settle)
            goal.zPosition = 25
            goal.run(.sequence([.wait(forDuration: 0.16), swirl]))
            run(.sequence([.wait(forDuration: 0.6), finale]))
            return
        }
        holeNode.removeAllActions()
        holeNode.run(.sequence([.wait(forDuration: 0.2), .scale(to: 1.2, duration: 0.08), .scale(to: 1, duration: 0.14)]))
        marble.run(.sequence([settle, swirl, finale]))
    }

    private func ringBurst(at center: CGPoint) {
        for i in 0..<2 {
            let ring = SKShapeNode(circleOfRadius: cell * 0.4)
            ring.strokeColor = i == 0 ? Palette.star : Palette.marble
            ring.lineWidth = 3
            ring.fillColor = .clear
            ring.position = center
            ring.zPosition = 31
            boardLayer.addChild(ring)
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
