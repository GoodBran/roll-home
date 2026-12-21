import SpriteKit

/// The landing screen: a bouncy title, a little board that plays itself, and a big Play button.
/// Every few rounds the demo marble rolls the wrong way and gives you a look.
final class HomeScene: SKScene {
    private var playButton: SKNode?
    private var levelsButton: SKNode?
    private var musicButton: SKNode?
    private var soundButton: SKNode?
    private var badgesButton: SKNode?
    private var title: [SKNode] = []

    // The demo board.
    private let demoRows = ["..#..", ".....", "#..H.", "....#", ".#...", "o...."]
    private lazy var demo = Level(twist: .none, rows: demoRows)!
    private let board = SKNode()
    private var demoCell: CGFloat = 40
    private var demoMarble: MarbleNode?
    private var demoPos = Cell(c: 0, r: 5)
    private var round = 0

    override func didMove(to view: SKView) {
        backgroundColor = Palette.background
        anchorPoint = .zero
        addChild(backdrop(size: size))
        let insets = GameDirector.shared.safeInsets
        let top = size.height - max(insets.top, 40)

        floatingBubbles()
        buildToggles(top: top)
        buildTitle(y: top - 86)
        buildDemo(center: CGPoint(x: size.width / 2, y: size.height * 0.5))
        buildButtons(bottom: max(insets.bottom, 16))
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
        icon.run(.repeatForever(.sequence([.wait(forDuration: 3), .rotate(byAngle: .pi * 2, duration: 0.6)])))
    }

    /// "Roll Home", one letter at a time, each dropping in with a bounce, then a wave every few seconds.
    private func buildTitle(y: CGFloat) {
        let text = Array("Roll Home")
        let font = roundedFont(54, .heavy)
        let widths = text.map { (String($0) as NSString).size(withAttributes: [.font: font]).width }
        var x = size.width / 2 - widths.reduce(0, +) / 2
        for (i, character) in text.enumerated() {
            defer { x += widths[i] }
            guard character != " " else { continue }
            let letter = TextNode(String(character), size: 54, weight: .heavy, color: i < 4 ? Palette.text : Palette.marbleEdge)
            letter.position = CGPoint(x: x + widths[i] / 2, y: y + 140)
            letter.alpha = 0
            addChild(letter)
            title.append(letter)
            let drop = SKAction.moveTo(y: y, duration: 0.38)
            drop.timingMode = .easeIn
            letter.run(.sequence([
                .wait(forDuration: 0.06 * Double(i)),
                .group([.fadeIn(withDuration: 0.1), drop]),
                .scaleX(to: 1.2, y: 0.78, duration: 0.06), .scale(to: 1, duration: 0.12),
            ]))
        }
        let wave = SKAction.run { [weak self] in
            guard let self else { return }
            for (i, letter) in self.title.enumerated() {
                letter.run(.sequence([
                    .wait(forDuration: 0.05 * Double(i)),
                    .moveBy(x: 0, y: 12, duration: 0.14), .moveBy(x: 0, y: -12, duration: 0.18),
                ]))
            }
        }
        run(.repeatForever(.sequence([.wait(forDuration: 4.5), wave])))

        let tagline = TextNode("A calm little marble puzzle", size: 16, weight: .semibold, color: Palette.faintText)
        tagline.position = CGPoint(x: size.width / 2, y: y - 44)
        tagline.alpha = 0
        addChild(tagline)
        tagline.run(.sequence([.wait(forDuration: 0.8), .fadeIn(withDuration: 0.4)]))
    }

    private func buildDemo(center: CGPoint) {
        demoCell = floor(min((size.width - 120) / CGFloat(demo.cols), size.height * 0.3 / CGFloat(demo.rows)))
        let width = demoCell * CGFloat(demo.cols)
        let height = demoCell * CGFloat(demo.rows)
        board.position = CGPoint(x: center.x - width / 2, y: center.y - height / 2)
        addChild(board)

        let frame = CGRect(x: -10, y: -10, width: width + 20, height: height + 20)
        let side = SKShapeNode(rect: frame.offsetBy(dx: 0, dy: -6), cornerRadius: 22)
        side.fillColor = UIColor(hex: 0xD6CBBA)
        side.strokeColor = .clear
        board.addChild(side)
        let face = SKShapeNode(rect: frame, cornerRadius: 22)
        face.fillColor = Palette.board
        face.strokeColor = .clear
        board.addChild(face)

        let rim = SKShapeNode(circleOfRadius: demoCell * 0.4)
        rim.fillColor = Palette.holeRim
        rim.strokeColor = .clear
        rim.position = spot(demo.hole)
        board.addChild(rim)
        let hole = SKShapeNode(circleOfRadius: demoCell * 0.33)
        hole.fillColor = Palette.hole
        hole.strokeColor = .clear
        hole.position = spot(demo.hole)
        board.addChild(hole)

        for block in demo.blocks {
            let rect = CGRect(x: spot(block).x - demoCell * 0.45, y: spot(block).y - demoCell * 0.45, width: demoCell * 0.9, height: demoCell * 0.9)
            let edge = SKShapeNode(rect: rect.offsetBy(dx: 0, dy: -3), cornerRadius: demoCell * 0.2)
            edge.fillColor = Palette.blockEdge
            edge.strokeColor = .clear
            board.addChild(edge)
            let top = SKShapeNode(rect: rect, cornerRadius: demoCell * 0.2)
            top.fillColor = Palette.block
            top.strokeColor = .clear
            board.addChild(top)
        }

        let marble = MarbleNode(radius: demoCell * 0.34)
        marble.position = spot(demo.start)
        marble.zPosition = 10
        board.addChild(marble)
        demoMarble = marble

        // The board swings in, then starts playing itself.
        board.setScale(0.6)
        board.alpha = 0
        board.zRotation = -0.15
        let swing = SKAction.group([.scale(to: 1, duration: 0.45), .fadeIn(withDuration: 0.3), .rotate(toAngle: 0.04, duration: 0.45)])
        swing.timingMode = .easeOut
        board.run(.sequence([.wait(forDuration: 0.5), swing, .rotate(toAngle: 0, duration: 0.3)])) { [weak self] in
            self?.playDemo()
        }
        // A gentle sway, like a tray held in two hands.
        board.run(.repeatForever(.sequence([.rotate(toAngle: 0.025, duration: 2.2), .rotate(toAngle: -0.025, duration: 2.2)])))
    }

    private func spot(_ cell: Cell) -> CGPoint {
        CGPoint(x: (CGFloat(cell.c) + 0.5) * demoCell, y: (CGFloat(demo.rows - cell.r) - 0.5) * demoCell)
    }

    private func buildButtons(bottom: CGFloat) {
        let next = GameDirector.shared.nextLevelIndex
        let play = makeButton("Play  ·  Level \(next + 1)", width: 250)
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
        let total = TextNode("★ \(earned) / \(GameDirector.shared.levels.count * 3)", size: 15, weight: .bold, color: Palette.star)
        total.position = CGPoint(x: size.width / 2, y: bottom + 40)
        addChild(total)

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
        marble.stretch(horizontal: direction.step.dc != 0)
        marble.look(CGFloat(direction.step.dc), CGFloat(-direction.step.dr))
        let move = SKAction.move(to: spot(result.end), duration: 0.12 + 0.07 * Double(steps))
        move.timingMode = .easeOut
        marble.run(.sequence([.wait(forDuration: 0.55), move])) { [weak self] in
            guard let self else { return }
            if result.intoHole {
                marble.mood = .happy
                marble.run(.sequence([
                    .group([.scale(to: 0.1, duration: 0.3), .fadeOut(withDuration: 0.3), .rotate(byAngle: .pi * 2, duration: 0.3)]),
                    .wait(forDuration: 0.8),
                    .move(to: self.spot(self.demo.start), duration: 0),
                    .run { marble.mood = .awake; marble.zRotation = 0 },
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
            .run { marble.look(0, -0.6, hold: 1.1) },
            .wait(forDuration: 1.3),
            back,
        ])) {
            then()
        }
    }

    // MARK: Touches

    private func refreshToggles() {
        musicButton?.childNode(withName: "icon")?.alpha = Sound.shared.musicOn ? 1 : 0.3
        if let sound = soundButton {
            sound.childNode(withName: "icon")?.removeFromParent()
            let icon = symbolSprite(Sound.shared.effectsOn ? "speaker.wave.2.fill" : "speaker.slash.fill", size: 14)
            icon.name = "icon"
            icon.alpha = Sound.shared.effectsOn ? 1 : 0.4
            sound.addChild(icon)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else { return }
        if let music = musicButton, music.hit(point, slop: 8) {
            Sound.shared.musicOn.toggle()
            pressPulse(music)
            Sound.shared.play(.tap)
            refreshToggles()
        } else if let sound = soundButton, sound.hit(point, slop: 8) {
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
        } else if let marble = demoMarble, marble.hit(convert(point, to: board), slop: 14) {
            // Poking the demo marble makes it flinch.
            if Badges.bump("poke") >= 10 { Badges.unlock(.poke) }
            marble.mood = .shy
            Sound.shared.play(.eep, volume: 0.6)
            marble.run(.wait(forDuration: 0.5)) { [weak marble] in marble?.mood = .awake }
        } else {
            // Tapping a title letter makes it hop.
            for letter in title where letter.hit(point, slop: 6) {
                letter.run(.sequence([.moveBy(x: 0, y: 16, duration: 0.12), .moveBy(x: 0, y: -16, duration: 0.16)]))
                Sound.shared.play(.pop, volume: 0.4)
            }
        }
    }
}
