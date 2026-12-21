import SpriteKit

/// The landing screen: a bouncy title, a little board that plays itself, and a big Play button.
/// Every few rounds the demo marble rolls the wrong way and gives you a look.
final class HomeScene: SKScene {
    private var playButton: SKNode?
    private var levelsButton: SKNode?
    private var musicButton: SKNode?
    private var soundButton: SKNode?
    private var hapticsButton: SKNode?
    private var badgesButton: SKNode?
    private var title: [SKSpriteNode] = []

    // The demo board.
    private let demoRows = ["__.__", "_.#._", "#..H.", "....#", ".#...", "o...."]
    private lazy var demo = Level(twist: .none, rows: demoRows)!
    private let board = SKNode()
    private var demoCell: CGFloat = 40
    private var demoMarble: MarbleNode?
    private var demoPos = Cell(c: 0, r: 5)
    private var round = 0

    override func didMove(to view: SKView) {
        Chapter.current = Chapter.of(index: GameDirector.shared.nextLevelIndex)
        backgroundColor = Palette.background
        anchorPoint = .zero
        addChild(backdrop(size: size))
        let insets = GameDirector.shared.safeInsets
        let top = size.height - max(insets.top, 40)

        if !UIAccessibility.isReduceMotionEnabled { floatingBubbles() }
        buildToggles(top: top)
        let bottom = max(insets.bottom, 16)
        let lower = bottom + 184
        let upper = buildTitle(top: top)
        buildDemo(center: CGPoint(x: size.width / 2, y: (lower + upper) / 2),
                  availableHeight: upper - lower)
        buildButtons(bottom: bottom)
    }

    // MARK: Building

    /// Soft coloured circles drifting up behind everything.
    private func floatingBubbles() {
        let colors = [Palette.marble, Palette.accent, Palette.star, UIColor(hex: 0x8FB8DE)]
        for i in 0..<9 {
            let r = CGFloat.random(in: 18...54)
            let bubble = SKShapeNode(circleOfRadius: r)
            bubble.fillColor = colors[i % colors.count].withAlphaComponent(0.1)
            bubble.strokeColor = .clear
            bubble.zPosition = -50
            bubble.position = CGPoint(x: CGFloat.random(in: 0...size.width), y: CGFloat.random(in: 0...size.height))
            addChild(bubble)
            let rise = SKAction.moveBy(x: CGFloat.random(in: -30...30), y: size.height + 120, duration: Double.random(in: 18...30))
            let reset = SKAction.run { [weak self, weak bubble] in
                guard let self, let bubble else { return }
                bubble.position = CGPoint(x: CGFloat.random(in: 0...self.size.width), y: -60)
            }
            bubble.run(.sequence([
                .moveTo(y: size.height + 60, duration: Double((size.height + 60 - bubble.position.y) / 40)),
                reset, .repeatForever(.sequence([rise, reset])),
            ]))
        }
    }

    private func buildToggles(top: CGFloat) {
        let haptics = circleButton("iphone.radiowaves.left.and.right", radius: 19, symbolSize: 15)
        haptics.position = CGPoint(x: size.width - 118, y: top - 6)
        addChild(haptics)
        hapticsButton = haptics
        let music = circleButton("music.note", radius: 19, symbolSize: 15)
        music.position = CGPoint(x: size.width - 74, y: top - 6)
        addChild(music)
        musicButton = music
        let sound = circleButton("speaker.wave.2.fill", radius: 19, symbolSize: 14)
        sound.position = CGPoint(x: size.width - 30, y: top - 6)
        addChild(sound)
        soundButton = sound
        refreshToggles()

        // The badge room, top left, with a count.
        let badges = SKNode()
        badges.position = CGPoint(x: 66, y: top - 6)
        let pill = SKShapeNode(rectOf: CGSize(width: 104, height: 38), cornerRadius: 19)
        pill.fillColor = Palette.tile
        pill.strokeColor = .clear
        badges.addChild(pill)
        let icon = symbolSprite("rosette", size: 17, color: Palette.marbleEdge)
        icon.position = CGPoint(x: -28, y: 0)
        badges.addChild(icon)
        let count = TextNode("\(Badges.count)/\(Badge.allCases.count)", size: 15, weight: .heavy)
        count.position = CGPoint(x: 12, y: 0)
        badges.addChild(count)
        addChild(badges)
        badgesButton = badges
        if !UIAccessibility.isReduceMotionEnabled {
            icon.run(.repeatForever(.sequence([.wait(forDuration: 3), .rotate(byAngle: .pi * 2, duration: 0.6)])))
        }
    }

    /// Assemble the overlapping frames from tools/export_logo.sh and return the top of the demo area.
    /// Reuse the actual title, including the O in HOME, in the final puzzle.
    static func finaleTitle(in scene: SKScene, top: CGFloat) -> CGPoint {
        let home = HomeScene(size: scene.size)
        _ = home.buildTitle(top: top, still: true)
        let target = home.title[5].position
        for child in home.children { child.removeFromParent(); scene.addChild(child) }
        return target
    }

    private func buildTitle(top: CGFloat, still: Bool = false) -> CGFloat {
        let sheet = SKTexture(imageNamed: "TitleLetters")
        let count = 8
        let width = min(size.width - 34, 390)
        let step = width / CGFloat(count + 1)
        let frameSize = CGSize(width: step * 2, height: step * 2)
        let y = top - (size.height < 730 ? 39 : 51) - step
        let reduceMotion = still || UIAccessibility.isReduceMotionEnabled
        for i in 0..<count {
            let rect = CGRect(x: CGFloat(i) / CGFloat(count), y: 0, width: 1 / CGFloat(count), height: 1)
            let letter = SKSpriteNode(texture: SKTexture(rect: rect, in: sheet), size: frameSize)
            letter.position = CGPoint(x: (size.width - width) / 2 + CGFloat(i + 1) * step, y: y)
            // The grinning marble sits in front of both its neighbours.
            letter.zPosition = i == 1 ? 2 : 1
            addChild(letter)
            title.append(letter)
            guard !reduceMotion else { continue }
            letter.position.y += step * 0.8
            letter.alpha = 0
            let drop = SKAction.moveTo(y: y, duration: 0.26)
            drop.timingMode = .easeIn
            letter.run(.sequence([
                .wait(forDuration: 0.06 * Double(i < 4 ? i : i + 1)),
                .group([.fadeIn(withDuration: 0.1), drop]),
                .scaleX(to: 1.08, y: 0.84, duration: 0.06), .scale(to: 1, duration: 0.12),
            ]), withKey: "entrance")
        }

        let tagline = TextNode("A calm little marble puzzle", size: 16, weight: .semibold, color: Palette.faintText)
        tagline.position = CGPoint(x: size.width / 2, y: y - step - 14)
        addChild(tagline)
        if !reduceMotion {
            for (i, letter) in title.enumerated() {
                let wave = SKAction.sequence([
                    .moveBy(x: 0, y: 12, duration: 0.14), .moveBy(x: 0, y: -12, duration: 0.18),
                    .wait(forDuration: 4.18),
                ])
                letter.run(.sequence([.wait(forDuration: 4.5 + 0.05 * Double(i)), .repeatForever(wave)]))
            }
            tagline.alpha = 0
            tagline.run(.sequence([.wait(forDuration: 0.8), .fadeIn(withDuration: 0.4)]))
        }
        return tagline.position.y - 12
    }

    private func buildDemo(center: CGPoint, availableHeight: CGFloat) {
        demoCell = floor(min((size.width - 100) / CGFloat(demo.cols), (availableHeight - 52) * 0.78 / CGFloat(demo.rows)))
        let width = demoCell * CGFloat(demo.cols)
        let height = demoCell * CGFloat(demo.rows)
        board.position = center
        addChild(board)

        let grid = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
        let art = BoardArt(level: demo, chapter: Chapter.current, gridRect: grid)
        board.addChild(art.shapedSurface(margin: 9))
        for r in 0..<demo.rows {
            for c in 0..<demo.cols {
                let cell = Cell(c: c, r: r)
                if demo.isOpen(cell), cell != demo.hole { board.addChild(art.floorMark(cell)) }
            }
        }
        for wall in art.buildWalls(demo.blocks) { board.addChild(wall.node) }
        let hole = art.holeLook(dark: false)
        hole.position = spot(demo.hole)
        board.addChild(hole)

        let marble = MarbleNode(radius: demoCell * 0.34)
        marble.position = spot(demo.start)
        marble.zPosition = 10
        board.addChild(marble)
        demoMarble = marble

        guard !UIAccessibility.isReduceMotionEnabled else { return }
        // The board swings in, then starts playing itself.
        board.setScale(0.6)
        board.alpha = 0
        board.zRotation = -0.15
        let swing = SKAction.group([.scale(to: 1, duration: 0.45), .fadeIn(withDuration: 0.3), .rotate(toAngle: 0.04, duration: 0.45)])
        swing.timingMode = .easeOut
        board.run(.sequence([.wait(forDuration: 0.36), swing, .rotate(toAngle: 0, duration: 0.3)])) { [weak self] in
            self?.playDemo()
            // Let the entrance finish before beginning the tray's gentle sway.
            self?.board.run(.repeatForever(.sequence([.rotate(toAngle: 0.025, duration: 2.2), .rotate(toAngle: -0.025, duration: 2.2)])))
        }
    }

    private func spot(_ cell: Cell) -> CGPoint {
        CGPoint(x: (CGFloat(cell.c) + 0.5 - CGFloat(demo.cols) / 2) * demoCell,
                y: (CGFloat(demo.rows) / 2 - CGFloat(cell.r) - 0.5) * demoCell)
    }

    private func buildButtons(bottom: CGFloat) {
        let next = GameDirector.shared.nextLevelIndex
        let verb = Progress.stars(for: next + 1) > 0 ? "Replay" : "Play"
        let play = makeButton("\(verb)  ·  Level \(next + 1)", width: 250)
        play.position = CGPoint(x: size.width / 2, y: bottom + 150)
        addChild(play)
        playButton = play

        let levels = SKNode()
        let plate = SKShapeNode(rectOf: CGSize(width: 250, height: 48), cornerRadius: 24)
        plate.fillColor = Palette.tile
        plate.strokeColor = .clear
        levels.addChild(plate)
        levels.addChild(TextNode("Levels", size: 18, weight: .bold))
        levels.position = CGPoint(x: size.width / 2, y: bottom + 88)
        addChild(levels)
        levelsButton = levels

        let earned = GameDirector.shared.levels.indices.reduce(0) { $0 + Progress.stars(for: $1 + 1) }
        let total = SKNode()
        let count = TextNode("\(earned) / \(GameDirector.shared.levels.count * 3)", size: 15, weight: .bold)
        count.position.x = 12
        total.addChild(count)
        let star = starNode(radius: 10, filled: true)
        star.position.x = -count.frame.width / 2 - 2
        total.addChild(star)
        total.position = CGPoint(x: size.width / 2, y: bottom + 40)
        addChild(total)

        guard !UIAccessibility.isReduceMotionEnabled else { return }
        for (i, node) in [play, levels, total].enumerated() {
            node.alpha = 0
            node.position.y -= 40
            let rise = SKAction.group([.moveBy(x: 0, y: 40, duration: 0.4), .fadeIn(withDuration: 0.3)])
            rise.timingMode = .easeOut
            node.run(.sequence([.wait(forDuration: 0.7 + 0.08 * Double(i)), rise]))
        }
        play.run(.sequence([.wait(forDuration: 1.6), .repeatForever(.sequence([
            .scale(to: 1.05, duration: 0.5), .scale(to: 1, duration: 0.5), .wait(forDuration: 1.2),
        ]))]))
    }

    // MARK: The demo

    private func playDemo() {
        round += 1
        demoPos = demo.start
        guard let path = demo.solution(from: demoPos) else { return }
        // Every third round the marble has other ideas.
        if round % 3 == 0 { misbehave(then: { [weak self] in self?.step(path[...]) }) } else { step(path[...]) }
    }

    private func step(_ path: ArraySlice<Direction>) {
        guard let marble = demoMarble, let direction = path.first else { return }
        let result = demo.slide(from: demoPos, direction)
        let steps = abs(result.end.c - demoPos.c) + abs(result.end.r - demoPos.r)
        demoPos = result.end
        let duration = 0.055 + 0.052 * Double(steps)
        let move = SKAction.move(to: spot(result.end), duration: duration)
        move.timingFunction = { Float(RollMotion.launch(Double($0), duration: duration)) }
        marble.run(.sequence([.wait(forDuration: 0.30), .run { [weak marble] in
            marble?.look(CGFloat(direction.step.dc), CGFloat(-direction.step.dr), hold: duration)
            marble?.stretch(horizontal: direction.step.dc != 0)
        }, move])) { [weak self, weak marble] in
            guard let self, let marble else { return }
            if result.intoHole {
                marble.mood = .happy
                marble.run(.sequence([
                    .group([.scale(to: 0.1, duration: 0.3), .fadeOut(withDuration: 0.3), .rotate(byAngle: .pi * 2, duration: 0.3)]),
                    .wait(forDuration: 0.25),
                    .move(to: self.spot(self.demo.start), duration: 0),
                    .run { [weak marble] in marble?.mood = .awake; marble?.zRotation = 0 },
                    .group([.fadeIn(withDuration: 0.2), .scale(to: 1, duration: 0.25)]),
                    .wait(forDuration: 0.6),
                ])) { [weak self] in self?.playDemo() }
            } else {
                marble.squash(horizontal: direction.step.dc != 0)
                self.step(path.dropFirst())
            }
        }
    }

    /// Rolls right instead of up, looks straight at you, then carries on as if nothing happened.
    private func misbehave(then: @escaping () -> Void) {
        guard let marble = demoMarble else { return }
        let result = demo.slide(from: demoPos, .right)
        marble.look(1, 0)
        let away = SKAction.move(to: spot(result.end), duration: 0.35)
        away.timingMode = .easeOut
        let back = SKAction.move(to: spot(demo.start), duration: 0.35)
        back.timingMode = .easeInEaseOut
        marble.run(.sequence([
            .wait(forDuration: 0.5), away,
            .run { [weak marble] in marble?.look(0, -0.6, hold: 1.1) },
            .wait(forDuration: 1.3),
            back,
        ])) {
            then()
        }
    }

    // MARK: Touches

    private func refreshToggles() {
        hapticsButton?.childNode(withName: "icon")?.alpha = Haptics.enabled ? 1 : 0.28
        musicButton?.childNode(withName: "icon")?.alpha = Sound.shared.musicOn ? 1 : 0.3
        if let sound = soundButton {
            sound.childNode(withName: "icon")?.removeFromParent()
            let icon = symbolSprite(Sound.shared.effectsOn ? "speaker.wave.2.fill" : "speaker.slash.fill", size: 14)
            icon.name = "icon"
            icon.alpha = Sound.shared.effectsOn ? 1 : 0.4
            sound.addChild(icon)
        }
    }

    override func didEvaluateActions() {
        if let demoMarble { demoMarble.rollWith(demoMarble) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
        if let haptics = hapticsButton, haptics.hit(point, slop: 3) {
            Haptics.enabled.toggle()
            Haptics.tap(.medium)
            pressPulse(haptics)
            Sound.shared.play(.tap)
            refreshToggles()
        } else if let music = musicButton, music.hit(point, slop: 3) {
            Sound.shared.musicOn.toggle()
            pressPulse(music)
            Sound.shared.play(.tap)
            refreshToggles()
        } else if let sound = soundButton, sound.hit(point, slop: 3) {
            Sound.shared.effectsOn.toggle()
            pressPulse(sound)
            Sound.shared.play(.tap)
            refreshToggles()
        } else if let play = playButton, play.hit(point, slop: 6) {
            pressPulse(play)
            Sound.shared.play(.tap)
            Haptics.tap(.light)
            GameDirector.shared.play(index: GameDirector.shared.nextLevelIndex)
        } else if let levels = levelsButton, levels.hit(point, slop: 6) {
            pressPulse(levels)
            Sound.shared.play(.tap)
            GameDirector.shared.showLevelSelect()
        } else if let badges = badgesButton, badges.hit(point, slop: 8) {
            pressPulse(badges)
            Sound.shared.play(.tap)
            GameDirector.shared.showBadges()
        } else if let marble = demoMarble, marble.alpha > 0.5,
                  convert(point, to: board).distance(to: marble.position) <= marble.radius + 14 {
            // Poking the demo marble makes it flinch.
            if Badges.bump("poke") >= 10 { Badges.unlock(.poke) }
            marble.mood = .shy
            Sound.shared.play(.eep, volume: 0.6)
            marble.run(.wait(forDuration: 0.5)) { [weak marble] in marble?.mood = .awake }
        } else if let letter = title.min(by: { abs($0.position.x - point.x) < abs($1.position.x - point.x) }),
                  letter.frame.contains(point), letter.action(forKey: "entrance") == nil {
            // The frames overlap. Only the closest letter should respond to a tap.
            if !UIAccessibility.isReduceMotionEnabled, letter.action(forKey: "hop") == nil {
                letter.run(.sequence([.moveBy(x: 0, y: 16, duration: 0.12), .moveBy(x: 0, y: -16, duration: 0.16)]),
                           withKey: "hop")
            }
            Sound.shared.play(.pop, volume: 0.4)
        }
    }
}
