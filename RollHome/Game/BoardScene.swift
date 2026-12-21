import SpriteKit

/// One level: a board of blocks, a marble and a hole. Swipe and the marble slides
/// until it hits something; rolling over the hole drops it in.
///
/// Twist levels (see `Twist`) change how the marble responds. That behaviour lives
/// in BoardScene+Twists.swift so this file reads like a normal puzzle game.
final class BoardScene: SKScene {
    let level: Level
    let index: Int
    let trust = TrustPlay()

    // Layout
    private(set) var gridRect = CGRect.zero
    var art: BoardArt { BoardArt(level: level, chapter: chapter, gridRect: gridRect) }
    var cellSize: CGSize { art.cellSize }
    var cell: CGFloat { art.cell }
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
    private var statusClock: StarClock?
    private weak var banner: SKNode?
    private(set) var backButton: SKNode?
    private(set) var restartButton: SKNode?
    private var overlay: CompleteOverlay?
    /// Darkness with a hole of light around the marble (dark levels only).
    var darkness: SKSpriteNode?

    // Play state
    enum State { case ready, moving, won }
    var state = State.ready {
        didSet {
            // Wait for a pause in play before running the solver. Fast swipes
            // only need one check, at the point where the marble comes to rest.
            if state == .ready, level.countsMoves { scheduleRouteCheck() }
        }
    }
    var play: PlayState
    var gridPos: Cell {
        get { play.marble }
        set { play.marble = newValue }
    }
    var holeIndex: Int { play.hole }
    var currentHole: Cell { level.holeCell(play) ?? level.hole }
    var moves = 0 {
        didSet { refreshStatus() }
    }
    private(set) var elapsed: TimeInterval = 0
    /// Freeze on the winning input, before the final slide, hop or fold plays out.
    var finishedAt: TimeInterval? {
        didSet { clearHintArtwork() }
    }
    /// Touching early dismisses the banner and starts the clock early too.
    private var clockStart: TimeInterval = 1.06
    var playTime: TimeInterval { max(0, (finishedAt ?? elapsed) - clockStart) }
    private var lastTime: TimeInterval?
    private var touchStart: CGPoint?
    private var hintTouch: UITouch?
    /// The current touch was used by a gesture (a pinch or a peel), not a swipe.
    var touchUsed = false
    /// A swipe made while the marble was still rolling, played as soon as it stops.
    private var queuedSwipe: Direction?
    private var advanceRoll: ((TimeInterval) -> Void)?

    // Twist state, used by BoardScene+Twists.swift
    var freePos = CGPoint.zero
    var freeVel = CGVector.zero
    var onGround = false
    var asleep = false
    var hiding = false
    var locked: Bool
    var aboveCup = false
    private var pinTouch: UITouch?
    private var steeringTouch: UITouch?
    private var elastic: SKShapeNode?
    private var boomerang = Boomerang()
    var micDenied = false
    var holdStartedAt: TimeInterval?
    var hints: HintPlan
    weak var hintFooter: SKNode?
    weak var hintNode: SKNode?
    var checkRouteAt: TimeInterval = .infinity
    var deadEndShown = false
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
        locked = level.twist.needsUnlock
        play = level.initialState
        hints = HintPlan(level: level)
        super.init(size: .zero)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    var safe: UIEdgeInsets {
        let insets = GameDirector.shared.safeInsets
        return UIEdgeInsets(top: max(insets.top, 40), left: insets.left, bottom: max(insets.bottom, 16), right: insets.right)
    }

    func point(_ cell: Cell) -> CGPoint { art.point(cell) }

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
        if level.trick == .title {
            addChild(backdrop(size: size))
        } else {
            addChild(chapterBackdrop(chapter, size: size))
        }
        addChild(boardLayer)
        buildTopBar()
        buildBoard()
        buildMarbles()
        if level.trick != .title { showBanner() }
        twistDidStart()
        if let trick = level.trick { startTrust(trick) }
        if index == 0, Progress.stars(for: 1) == 0 { scheduleSwipeLesson() }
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
        if let trick = level.trick { updateTrust(trick) }
        advanceRoll?(elapsed)
        if state == .ready, let queued = queuedSwipe {
            queuedSwipe = nil
            handleSwipe(queued)
        }
        refreshStatus()
        hintFooter?.isHidden = Toast.showing
        if state == .ready, finishedAt == nil, holdStartedAt == nil, hintTouch == nil, pinTouch == nil, !trust.capturing, !deadEndShown {
            updateHints()
        }
    }

    override func didEvaluateActions() {
        if level.twist == .tilt || level.twist == .breeze { marbleView?.rollWith(marble) }
        darkness?.position = marble.position
        if level.trick == .gravity { centerMaze() }
        if trust.carrying || level.trick == .stage || level.trick == .deja { marbleView?.rollWith(marble) }
    }

    // MARK: Building

    /// The moves and the stars still on offer, under the title.
    private func refreshStatus() {
        statusClock?.update(moves: moves, seconds: playTime)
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
        title.name = "levelTitle"
        title.zPosition = 41
        addChild(title)

        let status = StarClock(level: level, ink: statusInk, dark: chapter.isDark || level.twist == .dark)
        status.position = CGPoint(x: size.width / 2, y: y - 23)
        status.zPosition = 41
        addChild(status)
        statusClock = status
        refreshStatus()
    }

    /// A big "Level 7" that pops up over the board as the level opens, then floats away.
    private func showBanner() {
        let banner = SKNode()
        self.banner = banner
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
        if UIAccessibility.isReduceMotionEnabled {
            banner.run(.sequence([.wait(forDuration: 0.76), .fadeOut(withDuration: 0.3), .removeFromParent()]))
            return
        }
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
            if level.trick == .gravity { side = min(side, (space.width - 32) / (cols * 2 - 1)) }
            if level.trick == .title { side = min(side, (space.height - 244) / rows, 43) }
            let width = side * cols, height = side * rows
            let spare = space.height - 2 * pad - height
            gridRect = CGRect(x: space.midX - width / 2, y: space.minY + pad + spare * 0.42, width: width, height: height)
            if level.trick == .title { gridRect.origin.y = space.midY - height/2 - 20 }
            boardFrame = gridRect.insetBy(dx: -pad, dy: -pad)
        }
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
            boardLayer.addChild(art.shapedSurface(margin: boardFrame.maxX - gridRect.maxX))
        }

        decorateBoard()
        if level.twist != .breeze { drawGridDots() }
        buildHole()
        if let painted = level.paintedHole {
            let node = art.holeLook(dark: false)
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
            for (i, wall) in art.buildWalls(level.blocks).enumerated() {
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
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        node.setScale(0.4)
        node.alpha = 0
        node.position.y += 18
        let fall = SKAction.group([.scale(to: 1, duration: 0.26), .moveBy(x: 0, y: -18, duration: 0.26), .fadeIn(withDuration: 0.12)])
        fall.timingMode = .easeOut
        node.run(.sequence([.wait(forDuration: 0.01 * Double(order)), fall]))
    }

    private func popIn(_ node: SKNode, after delay: TimeInterval) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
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
                if level.trick == .escape, level.onRim(spot) { continue }
                let mark = art.floorMark(spot)
                mark.zPosition = 1
                boardLayer.addChild(mark)
                dotNodes[spot] = mark
            }
        }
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
            holeNode.addChild(art.holeLook(dark: level.twist == .dark))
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
        marble.run(.sequence([.wait(forDuration: 0.12), .scale(to: 1.1, duration: 0.12),
                              .scale(to: 1, duration: 0.09)]), withKey: "entrance")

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
            node.run(.sequence([.wait(forDuration: 0.18), .scale(to: 1.1, duration: 0.12),
                                .scale(to: 1, duration: 0.09)]), withKey: "entrance")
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

    // MARK: Touches

    private func beginPlay() {
        removeAction(forKey: "swipeLesson")
        for piece in [marble, twinNode].compactMap({ $0 }) where piece.action(forKey: "entrance") != nil {
            piece.removeAction(forKey: "entrance")
            piece.setScale(1)
        }
        if elapsed < clockStart {
            clockStart = elapsed
            banner?.removeAllActions()
            banner?.run(.sequence([.fadeOut(withDuration: 0.1), .removeFromParent()]))
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard hintTouch == nil, let touch = touches.first else { return }
        let point = touch.location(in: self)
        // Keep a hint request out of the level's touch, hold and pinch mechanics.
        if !trust.capturing, touchStart == nil, pinTouch == nil, let footer = hintFooter, !footer.isHidden, footer.hit(point, slop: 6) {
            hintTouch = touch
            return
        }
        if level.control == .pin, !locked, overlay == nil, state == .ready {
            // The holding finger is independent of the one drawing a swipe.
            if touchStart == nil, pinTouch == nil, let pin = touches.first(where: { nearMarble($0.location(in: self)) }) {
                beginPlay()
                pinTouch = pin
                signal(at: marble.position)
                Haptics.tap(.light)
            }
            if let pinTouch, steeringTouch == nil, let other = touches.first(where: { $0 != pinTouch }) {
                steeringTouch = other
                touchStart = other.location(in: self)
                touchUsed = false
                return
            }
            if pinTouch != nil { return }
        }
        if level.trick != nil, overlay == nil, state == .ready,
           trustBegan(point, touches: event?.allTouches ?? touches) {
            beginPlay()
            touchStart = nil
            return
        }
        if (event?.allTouches?.count ?? 1) >= 2 {
            guard state != .won, overlay == nil else { return }
            gestureTouchesBegan(event?.allTouches ?? touches)
            return
        }
        guard state != .won || overlay != nil else { return }
        touchStart = point
        touchUsed = false
        boomerang = Boomerang()
        if overlay == nil, state != .won {
            beginPlay()
            if level.control.startsAtHole(after: moves), nearHole(point) {
                signal(at: holeNode.position)
                Haptics.tap(.light)
            }
            if level.control == .handoff, !level.control.startsAtHole(after: moves), nearMarble(point) {
                signal(at: marble.position)
                Haptics.tap(.light)
            }
            gestureTouchBegan(point)
            twistTouchBegan(point)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard hintTouch == nil, overlay == nil, state != .won else { return }
        if trust.capturing {
            if let touch = touches.first { trustMoved(touch.location(in: self), touches: event?.allTouches ?? touches) }
            return
        }
        gestureTouchesMoved(event?.allTouches ?? touches)
        if let pinTouch {
            if !touchUsed, let steeringTouch, touches.contains(steeringTouch), let start = touchStart {
                let end = steeringTouch.location(in: self)
                if start.distance(to: end) >= 14 {
                    touchUsed = true
                    sendSwipe(from: start, to: end, pin: pinTouch.location(in: self))
                }
            }
            return
        }
        if level.control == .boomerang, !locked, !touchUsed, pinchStart == nil, let start = touchStart,
           let end = touches.first?.location(in: self) {
            let waiting = boomerang.tip == nil
            boomerang.drag(from: start, to: end)
            if waiting, boomerang.tip != nil {
                Haptics.tap(.light)
                signal(at: boardLayer.convert(start, from: self))
            }
            return
        }
        if level.control == .sling, let start = touchStart, let end = touches.first?.location(in: self) {
            stretchElastic(from: start, to: end)
            return
        }
        // Ordinary swipes count as soon as the finger has clearly moved.
        guard !touchUsed, peelStart == nil, pinchStart == nil, (event?.allTouches?.count ?? 1) == 1,
              let start = touchStart, let point = touches.first?.location(in: self),
              max(abs(point.x - start.x), abs(point.y - start.y)) >= 14 else { return }
        touchUsed = true
        sendSwipe(from: start, to: point)
    }

    /// The way a drag points, turned with the board when it has been turned.
    private func swipeDirection(_ dx: CGFloat, _ dy: CGFloat) -> Direction {
        let angle = -boardLayer.zRotation
        let bx = dx * cos(angle) - dy * sin(angle)
        let by = dx * sin(angle) + dy * cos(angle)
        return abs(bx) > abs(by) ? (bx > 0 ? .right : .left) : (by > 0 ? .up : .down)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let hintTouch {
            guard touches.contains(hintTouch) else { return }
            self.hintTouch = nil
            if let footer = hintFooter, !footer.isHidden, footer.hit(hintTouch.location(in: self), slop: 6) {
                requestHint()
            }
            return
        }
        if trust.capturing, let touch = touches.first {
            trustEnded(touch.location(in: self))
            return
        }
        if let pinTouch {
            if let steeringTouch, touches.contains(steeringTouch) || touches.contains(pinTouch) {
                if !touchUsed, touches.contains(steeringTouch), let start = touchStart {
                    let end = steeringTouch.location(in: self)
                    if start.distance(to: end) >= 14 {
                        sendSwipe(from: start, to: end, pin: pinTouch.location(in: self))
                    }
                }
                self.steeringTouch = nil
                touchStart = nil
            }
            if touches.contains(pinTouch) { self.pinTouch = nil }
            return
        }
        clearElastic()
        let stillDown = event?.allTouches?.filter { $0.phase != .ended && $0.phase != .cancelled }.count ?? 0
        if stillDown == 0 { pinchStart = nil }
        guard let touch = touches.first, let start = touchStart else { return }
        touchStart = nil
        peelStart = nil
        twistTouchEnded()
        let end = touch.location(in: self)
        guard !touchUsed else { return }
        let dx = end.x - start.x
        let dy = end.y - start.y
        if let overlay {
            if hypot(dx, dy) < 22 { overlay.handleTap(end) }
            return
        }
        guard state != .won else { return }
        if level.control == .boomerang, !locked, boomerang.tip != nil {
            sendSwipe(from: start, to: end)
            return
        }
        if max(abs(dx), abs(dy)) < 14 {
            handleTap(end)
            return
        }
        sendSwipe(from: start, to: end)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if trust.capturing { trustEnded(.zero, cancelled: true) }
        if let hintTouch {
            if touches.contains(hintTouch) { self.hintTouch = nil }
            return
        }
        pinTouch = nil
        steeringTouch = nil
        clearElastic()
        touchStart = nil
        peelStart = nil
        pinchStart = nil
        twistTouchEnded()
    }

    private func handleTap(_ point: CGPoint) {
        if level.trick != nil, trustTap(point) { return }
        if let back = backButton, back.hit(point, slop: 18) {
            pressPulse(back)
            Sound.shared.play(.tap)
            GameDirector.shared.showLevelSelect()
        } else if let restart = restartButton, restart.hit(point, slop: 18) {
            pressPulse(restart)
            Sound.shared.play(.tap)
            if trustRestart() || twistHandledRestart() { return }
            GameDirector.shared.restart()
        } else if level.control == .tap, boardFrame.contains(point) {
            let dx = point.x - gridRect.midX, dy = point.y - gridRect.midY
            guard hypot(dx, dy) > cell * 0.35 else { squish(); return }
            signal(at: boardLayer.convert(point, from: self))
            handleSwipe(swipeDirection(dx, dy))
        }
    }

    private func nearMarble(_ point: CGPoint) -> Bool {
        boardLayer.convert(point, from: self).distance(to: marble.position) < max(32, cell * 0.8)
    }

    private func nearHole(_ point: CGPoint) -> Bool {
        boardLayer.convert(point, from: self).distance(to: holeNode.position) < max(32, cell * 0.8)
    }

    private func sendSwipe(from start: CGPoint, to end: CGPoint, pin: CGPoint? = nil) {
        guard !locked else {
            handleSwipe(swipeDirection(end.x - start.x, end.y - start.y))
            return
        }
        let target: CGPoint?
        switch level.control {
        case .tap: target = nil
        case .pin: target = state == .ready && pin.map(nearMarble) == true ? end : nil
        case .boomerang: target = boomerang.release(from: start, at: end)
        case .sling: target = start.distance(to: end) >= 36 ? end : nil
        case .anchor, .handoff, .chase:
            let valid = level.control.startsAtHole(after: moves) ? nearHole(start) : nearMarble(start)
            target = valid && state == .ready ? end : nil
        default: target = end
        }
        guard let target else {
            if state == .ready { squish() }
            return
        }
        handleSwipe(swipeDirection(target.x - start.x, target.y - start.y))
    }

    /// A band follows the pull. It changes colour as soon as release will launch.
    private func stretchElastic(from start: CGPoint, to end: CGPoint) {
        guard state == .ready else { return }
        let length = start.distance(to: end)
        if length < 4 { clearElastic(); return }
        let band = elastic ?? SKShapeNode()
        if elastic == nil {
            band.lineCap = .round
            band.zPosition = 18
            band.lineWidth = 4
            boardLayer.addChild(band)
            elastic = band
        }
        let unit = CGVector(dx: (end.x - start.x) / length, dy: (end.y - start.y) / length)
        let reach = marbleRadius + min(cell * 0.85, length * 0.65)
        let path = CGMutablePath()
        for side: CGFloat in [-1, 1] {
            path.move(to: CGPoint(x: -unit.dy * marbleRadius * side, y: unit.dx * marbleRadius * side))
            path.addLine(to: CGPoint(x: unit.dx * reach, y: unit.dy * reach))
        }
        band.position = marble.position
        band.path = path
        band.strokeColor = length >= 36 ? Palette.marble : Palette.faintText
        marbleView?.look(-unit.dx, -unit.dy, hold: 0.2)
    }

    private func clearElastic() {
        elastic?.removeFromParent()
        elastic = nil
    }

    private func handleSwipe(_ direction: Direction) {
        guard finishedAt == nil else { return }
        guard state == .ready else {
            if state == .moving { queuedSwipe = direction }
            return
        }
        hintNode?.removeFromParent()
        if let trick = level.trick, trustHandlesSwipe(trick, direction) { return }
        let heading = level.mapped(direction, after: moves)
        if twistHandledSwipe(heading) { return }
        slide(heading)
    }

    // MARK: Moving

    func slide(_ direction: Direction) {
        let before = play
        guard let result = level.move(before, direction), let end = result.route.last else {
            bump(direction)
            return
        }
        if finishedAt == nil, result.rolledIn || result.caught, !trustExtraFinish { finishedAt = elapsed }
        if let trick = level.trick { trustWillRoll(trick, before: before, result: result) }
        moves += 1
        state = .moving
        play = result.state
        let route = result.route
        let start = before.marble
        let steps = route.count
        let motion = RollMotion(start: start, route: route, swipe: direction,
                                pillows: level.pillows, secondsPerCell: 0.036)
        let finalDirection = motion.legs.last!.direction
        marble.removeAction(forKey: "bump")
        marbleView?.stretch(horizontal: direction.step.dc != 0)
        marbleView?.look(CGFloat(direction.step.dc), CGFloat(-direction.step.dr), hold: motion.duration)
        Sound.shared.play(.roll, volume: min(0.35 + 0.08 * Float(steps), 0.85))

        let finish = { [weak self] in
            guard let self else { return }
            if let trick = self.level.trick { self.trustDidRoll(trick) }
            if result.rolledIn {
                if self.trustExtraFinish {
                    self.presentFalseFinish()
                    self.queuedSwipe = nil
                    return
                }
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
            }
        }

        if level.twist == .dice {
            dieView?.tumble(direction, to: play.die?.top ?? 1, duration: 0.145)
            let move = SKAction.move(to: point(end), duration: 0.145)
            move.timingMode = .easeInEaseOut
            marble.run(move, completion: finish)
            return
        }

        let began = elapsed
        var entered = -1
        var travelled = 0.0
        advanceRoll = { [weak self] now in
            guard let self else { return }
            let time = now - began
            let sample = motion.sample(at: time)
            // Integrate turns on their own axes, even when a frame crosses a corner.
            for index in max(0, entered)...sample.leg {
                let leg = motion.legs[index]
                if index != entered {
                    self.enterLeg(leg, first: index == 0)
                    entered = index
                    travelled = 0
                }
                let travel = index == sample.leg ? sample.travel : (leg.pressesPillow ? 0 : 1)
                let distance = (travel - travelled) * self.cell
                let step = leg.direction.step
                self.marbleView?.roll(dx: CGFloat(step.dc) * distance, dy: -CGFloat(step.dr) * distance)
                travelled = travel
            }
            let step = motion.legs[sample.leg].direction.step
            let anchor = self.point(sample.anchor)
            self.marble.position = CGPoint(x: anchor.x + CGFloat(step.dc) * self.cellSize.width * sample.offset,
                                           y: anchor.y - CGFloat(step.dr) * self.cellSize.height * sample.offset)
            self.marble.alpha = sample.opacity
            if time >= motion.duration {
                self.advanceRoll = nil
                self.marble.position = self.point(end)
                self.marbleView?.settleFace()
                self.crossTile(end)
                finish()
            }
        }
    }

    private func crossTile(_ spot: Cell) {
        if level.ghosts.contains(spot) { revealGhost(spot) }
        if spot == level.paintedHole, !play.peeled { rollOverPaint() }
    }

    private func enterLeg(_ leg: RollMotion.Leg, first: Bool) {
        let spot = leg.from
        if leg.pressesPillow {
            let step = leg.direction.step
            let pillow = Cell(c: spot.c + step.dc, r: spot.r + step.dr)
            pillowBounce(pillow, dx: CGFloat(step.dc), dy: CGFloat(-step.dr))
            return
        }
        guard !first else { return }
        crossTile(spot)
        if level.arrows[spot] != nil {
            arrowTurn(spot)
            marbleView?.look(CGFloat(leg.direction.step.dc), CGFloat(-leg.direction.step.dr))
        }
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
        let shrink = SKAction.scale(to: 0, duration: 0.065)
        shrink.timingMode = .easeIn
        let grow = SKAction.scale(to: 1.1, duration: 0.075)
        grow.timingMode = .easeOut
        holeNode.run(.sequence([
            shrink, .move(to: target, duration: 0), .run { Sound.shared.play(.pop, volume: 0.55) },
            grow, .scale(to: 1, duration: 0.045),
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
        let origin = point(gridPos)
        let nudge = CGPoint(x: origin.x + dx, y: origin.y + dy)
        marble.run(.sequence([.move(to: nudge, duration: 0.05), .move(to: origin, duration: 0.08)]), withKey: "bump")
        marbleView?.look(CGFloat(direction.step.dc), CGFloat(-direction.step.dr))
        marbleView?.squash(horizontal: direction.step.dc != 0)
        Sound.shared.play(.knock, volume: 0.35)
        Haptics.tap(.soft)
        bumps += 1
        if bumps >= 15 { Badges.unlock(.wrongWay) }
        let beyond = Cell(c: gridPos.c + direction.step.dc, r: gridPos.r + direction.step.dr)
        if level.invisibleWalls.contains(beyond) { revealWall(beyond) }
        flashShadow(beyond)
    }

    /// The marble spirals down into the hole. On the "who's home" level the hole slides
    /// under the still marble instead, and the marble drops.
    func dropIntoHole() {
        guard state != .won else { return }
        state = .won
        trust.drag = nil
        pinTouch = nil
        steeringTouch = nil
        clearElastic()
        touchStart = nil
        queuedSwipe = nil
        if finishedAt == nil { finishedAt = elapsed }
        refreshStatus()
        Haptics.tap(.medium)
        marbleView?.mood = .happy
        twinView?.mood = .happy
        Sound.shared.play(.plunk)
        let center = trust.finishPoint ?? point(currentHole)
        let settle = SKAction.move(to: center, duration: 0.14)
        settle.timingMode = .easeOut
        let swirl = SKAction.group([
            .rotate(byAngle: UIAccessibility.isReduceMotionEnabled ? 0 : .pi * 3, duration: 0.4),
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
        // Round up so a time just over the limit never looks like a tie.
        let tenths = max(1, Int(ceil(playTime * 10 - 1e-9)))
        let previousBest = Progress.bestTenths(for: index + 1)
        Progress.record(number: index + 1, stars: stars, tenths: tenths)
        Badges.levelFinished(level, number: index + 1, playTime: playTime)
        Haptics.success()
        Sound.shared.play(.win, volume: 0.8)
        let card = CompleteOverlay(sceneSize: size, index: index, stars: stars, tenths: tenths, moves: moves, previousBest: previousBest)
        card.zPosition = 1000
        addChild(card)
        overlay = card
    }
}
