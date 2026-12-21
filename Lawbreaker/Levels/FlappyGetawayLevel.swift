import SpriteKit

/// LAW #2: a flappy-style escape where tapping does nothing useful.
/// The way to break the law: blow into the mic to give the getaway pigeon lift.
final class FlappyGetawayLevel: LevelScene {
    override var lawText: String { "Thou shalt tap to flap." }
    override var hints: [String] {
        [
            "Pigeons don't care about fingers. They ride the wind.",
            "Blow steadily into the bottom of your phone, near the charging port.",
        ]
    }
    override var sceneColor: UIColor { Theme.night }

    private enum State { case perched, flying, crashed }

    private final class Wall {
        let node: SKNode
        let gapY: CGFloat
        var passed = false
        init(node: SKNode, gapY: CGFloat) {
            self.node = node
            self.gapY = gapY
        }
    }

    private var state = State.perched
    private let bird = SKNode()
    private let wing = SKShapeNode(ellipseOf: CGSize(width: 22, height: 13))
    private let birdRadius: CGFloat = 18
    private var birdVY: CGFloat = 0
    private let scroller = SKNode()
    private var walls: [Wall] = []
    private var passedCount = 0
    private let totalWalls = 5
    private let wallWidth: CGFloat = 70
    private let spacing: CGFloat = 270
    private let scrollSpeed: CGFloat = 150
    private let gravityPull: CGFloat = 950
    private let blowThreshold: CGFloat = 0.32
    private let progress = makeLabel("", size: 18, color: Theme.paper, font: Theme.bold)
    private let meter = SKNode()
    private let meterFill = SKSpriteNode(color: Theme.mustard, size: CGSize(width: 90, height: 10))
    private var micDenied = false
    private var activeTouches = 0

    private var groundY: CGFloat { playBottom + 56 }
    private var perch: CGPoint { CGPoint(x: size.width * 0.28, y: groundY + 150 + birdRadius) }
    private var gap: CGFloat { min(250, (playTop - groundY) * 0.36) }

    // MARK: Build

    override func buildLevel() {
        let moon = makeCircle(34, fill: UIColor(red: 0.98, green: 0.94, blue: 0.78, alpha: 1), line: 0)
        moon.position = CGPoint(x: size.width - 70, y: playTop - 70)
        world.addChild(moon)
        for _ in 0..<36 {
            let star = makeCircle(CGFloat.random(in: 1...2.2), fill: .white, line: 0)
            star.alpha = CGFloat.random(in: 0.4...0.9)
            star.position = CGPoint(x: .random(in: 0...size.width), y: .random(in: groundY + 200...size.height))
            world.addChild(star)
        }

        world.addChild(scroller)
        scroller.zPosition = 5

        // The prison the pigeon is escaping from; it scrolls away once the flight starts.
        let prison = makeBox(CGSize(width: 190, height: 150), radius: 2, fill: UIColor(white: 0.45, alpha: 1), line: 3)
        prison.position = CGPoint(x: perch.x, y: groundY + 75)
        let sign = makeLabel("STATE PEN", size: 16, color: Theme.paper)
        sign.position = CGPoint(x: 0, y: 46)
        prison.addChild(sign)
        for i in 0..<3 {
            let window = makeBox(CGSize(width: 30, height: 36), radius: 2, fill: Theme.night, line: 2)
            window.position = CGPoint(x: CGFloat(i - 1) * 54, y: -8)
            for b in 0..<3 {
                let bar = SKSpriteNode(color: Theme.iron, size: CGSize(width: 3, height: 36))
                bar.position = CGPoint(x: CGFloat(b - 1) * 8, y: 0)
                window.addChild(bar)
            }
            prison.addChild(window)
        }
        scroller.addChild(prison)

        let ground = SKSpriteNode(color: UIColor(red: 0.16, green: 0.2, blue: 0.16, alpha: 1), size: CGSize(width: size.width, height: groundY))
        ground.anchorPoint = .zero
        ground.zPosition = 6
        world.addChild(ground)

        buildBird()
        bird.position = perch
        bird.zPosition = 10
        world.addChild(bird)
        bird.run(.repeatForever(.sequence([.moveBy(x: 0, y: 3, duration: 0.4), .moveBy(x: 0, y: -3, duration: 0.4)])), withKey: "idle")

        progress.position = CGPoint(x: size.width / 2, y: playTop - 20)
        progress.zPosition = 20
        world.addChild(progress)
        updateProgress()

        let meterBack = SKSpriteNode(color: UIColor.white.withAlphaComponent(0.2), size: CGSize(width: 90, height: 10))
        meterBack.anchorPoint = CGPoint(x: 0, y: 0.5)
        meterFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        meterFill.xScale = 0
        let meterLabel = makeLabel("WIND", size: 12, color: Theme.paper, font: Theme.bold)
        meterLabel.position = CGPoint(x: -24, y: 0)
        meter.addChild(meterBack)
        meter.addChild(meterFill)
        meter.addChild(meterLabel)
        meter.position = CGPoint(x: size.width / 2 - 45, y: playTop - 46)
        meter.zPosition = 20
        meter.isHidden = true
        world.addChild(meter)
    }

    private func buildBird() {
        let body = makeCircle(birdRadius, fill: UIColor(white: 0.72, alpha: 1), line: 2.5)
        bird.addChild(body)
        let belly = makeCircle(9, fill: UIColor(white: 0.86, alpha: 1), line: 0)
        belly.position = CGPoint(x: 3, y: -6)
        bird.addChild(belly)
        let eye = makeCircle(5, fill: .white, line: 1.5)
        eye.position = CGPoint(x: 8, y: 6)
        let pupil = makeCircle(2, fill: Theme.ink, line: 0)
        pupil.position = CGPoint(x: 1.5, y: 0)
        eye.addChild(pupil)
        bird.addChild(eye)
        let beakPath = CGMutablePath()
        beakPath.move(to: CGPoint(x: 15, y: 4))
        beakPath.addLine(to: CGPoint(x: 27, y: 0))
        beakPath.addLine(to: CGPoint(x: 15, y: -4))
        beakPath.closeSubpath()
        let beak = SKShapeNode(path: beakPath)
        beak.fillColor = Theme.mustard
        beak.strokeColor = Theme.ink
        beak.lineWidth = 1.5
        bird.addChild(beak)
        wing.fillColor = UIColor(white: 0.58, alpha: 1)
        wing.strokeColor = Theme.ink
        wing.lineWidth = 2
        wing.position = CGPoint(x: -6, y: 0)
        bird.addChild(wing)
    }

    // MARK: Play

    override func levelDidBegin() {
        InputHub.shared.startMic { [weak self] listening in
            guard let self, !listening else { return }
            self.micDenied = true
            let note = makeLabel(
                "No mic access. Hold two fingers on the screen to blow instead.",
                size: 15, color: Theme.paper, font: Theme.medium, width: self.size.width - 60
            )
            note.position = CGPoint(x: self.size.width / 2, y: self.playTop - 80)
            note.zPosition = 20
            self.world.addChild(note)
        }
    }

    override func levelWillExit() {
        InputHub.shared.stopMic()
    }

    override func levelUpdate(_ dt: TimeInterval) {
        let dt = CGFloat(dt)
        let fallbackBlow: CGFloat = (micDenied && activeTouches >= 2) ? 0.9 : 0
        let blow = max(InputHub.shared.micLevel, fallbackBlow)
        if blow > 0.45 { meter.isHidden = false }
        meterFill.xScale = blow

        switch state {
        case .perched:
            if blow > blowThreshold + 0.05 { takeOff(lift: 220) }
        case .flying:
            fly(dt: dt, blow: blow)
        case .crashed:
            break
        }
    }

    private func fly(dt: CGFloat, blow: CGFloat) {
        birdVY -= gravityPull * dt
        if blow > blowThreshold {
            birdVY += (blow - blowThreshold) / (1 - blowThreshold) * 3000 * dt
        }
        birdVY = min(max(birdVY, -520), 430)
        bird.position.y += birdVY * dt
        bird.zRotation = min(max(birdVY * 0.0016, -0.9), 0.5)
        let ceiling = playTop - birdRadius - 30
        if bird.position.y > ceiling {
            bird.position.y = ceiling
            birdVY = min(birdVY, 0)
        }

        scroller.position.x -= scrollSpeed * dt

        for wall in walls {
            let wallX = scroller.position.x + wall.node.position.x
            if !wall.passed, wallX + wallWidth / 2 < bird.position.x - birdRadius {
                wall.passed = true
                passedCount += 1
                Haptics.tap(.light)
                updateProgress()
                if passedCount == totalWalls {
                    solve(stamp: "ESCAPED!")
                    return
                }
            }
            let r = birdRadius * 0.8
            let overlapsX = abs(wallX - bird.position.x) < wallWidth / 2 + r
            let outsideGap = bird.position.y - r < wall.gapY - gap / 2 || bird.position.y + r > wall.gapY + gap / 2
            if overlapsX, outsideGap {
                crash()
                return
            }
        }

        if bird.position.y - birdRadius < groundY { crash() }
    }

    override func levelTouchBegan(_ point: CGPoint, touch: UITouch) {
        activeTouches += 1
        flapWing()
        switch state {
        case .perched:
            // Tapping hops the pigeon off the roof... and straight down.
            quip("flap?", at: CGPoint(x: bird.position.x, y: bird.position.y + 20), color: Theme.paper)
            takeOff(lift: 160)
        case .flying:
            quip("*flap*", at: CGPoint(x: bird.position.x, y: bird.position.y + 20), color: Theme.paper, size: 16)
            birdVY -= 60
        case .crashed:
            break
        }
    }

    override func levelTouchEnded(_ point: CGPoint, touch: UITouch) {
        activeTouches = max(0, activeTouches - 1)
    }

    private func flapWing() {
        wing.run(.sequence([.scaleY(to: -0.6, duration: 0.06), .scaleY(to: 1, duration: 0.08)]))
    }

    private func takeOff(lift: CGFloat) {
        bird.removeAction(forKey: "idle")
        state = .flying
        birdVY = lift
        spawnWalls()
    }

    private func spawnWalls() {
        walls.forEach { $0.node.removeFromParent() }
        walls = []
        let low = groundY + gap / 2 + 50
        let high = max(low, playTop - gap / 2 - 60)
        for i in 0..<totalWalls {
            let gapY = CGFloat.random(in: low...high)
            let node = makeWall(gapY: gapY)
            node.position = CGPoint(x: size.width + 120 + CGFloat(i) * spacing - scroller.position.x, y: 0)
            scroller.addChild(node)
            walls.append(Wall(node: node, gapY: gapY))
        }
    }

    private func makeWall(gapY: CGFloat) -> SKNode {
        let node = SKNode()
        let brick = UIColor(red: 0.55, green: 0.32, blue: 0.24, alpha: 1)
        let bottomHeight = gapY - gap / 2 - groundY
        let topStart = gapY + gap / 2
        let pieces: [(y: CGFloat, height: CGFloat, capY: CGFloat)] = [
            (groundY + bottomHeight / 2, bottomHeight, gapY - gap / 2 - 6),
            (topStart + (size.height - topStart) / 2, size.height - topStart, topStart + 6),
        ]
        for piece in pieces where piece.height > 0 {
            let wall = SKSpriteNode(color: brick, size: CGSize(width: wallWidth, height: piece.height))
            wall.position = CGPoint(x: 0, y: piece.y)
            node.addChild(wall)
            let cap = SKSpriteNode(color: Theme.iron, size: CGSize(width: wallWidth + 10, height: 12))
            cap.position = CGPoint(x: 0, y: piece.capY)
            node.addChild(cap)
        }
        return node
    }

    private func crash() {
        state = .crashed
        fail("BUSTED!")
        bird.run(.rotate(toAngle: -1.4, duration: 0.2))
        run(.sequence([.wait(forDuration: 1.0), .run { [weak self] in self?.reset() }]))
    }

    private func reset() {
        walls.forEach { $0.node.removeFromParent() }
        walls = []
        passedCount = 0
        updateProgress()
        scroller.position = .zero
        bird.position = perch
        bird.zRotation = 0
        birdVY = 0
        state = .perched
        bird.run(.repeatForever(.sequence([.moveBy(x: 0, y: 3, duration: 0.4), .moveBy(x: 0, y: -3, duration: 0.4)])), withKey: "idle")
    }

    private func updateProgress() {
        progress.text = "Walls cleared: \(passedCount) / \(totalWalls)"
    }
}
