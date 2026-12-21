import SpriteKit

/// LAW #3: a point-and-click cell where the key is always out of reach.
/// The way to break the law: take a real screenshot to "copy" the key.
final class PhotographKeyLevel: LevelScene {
    override var lawText: String { "Thou shalt tap an item to pick it up." }
    override var hints: [String] {
        [
            "You'll never reach that key. But you could make a copy of it…",
            "Take a screenshot: press the side button and volume up together.",
        ]
    }
    override var sceneColor: UIColor { Theme.stone }

    private let key = makeKey()
    private let sleepingGuard = SKNode()
    private let sign = SKNode()
    private let door = SKNode()
    private let lock = SKNode()
    private let bars = SKNode()
    private var reaching = false
    private var copying = false

    private var floorY: CGFloat { playBottom + size.height * 0.16 }
    private var doorHalfWidth: CGFloat { 75 }

    // MARK: Build

    override func buildLevel() {
        let floor = SKSpriteNode(color: UIColor(red: 0.55, green: 0.52, blue: 0.47, alpha: 1), size: CGSize(width: size.width, height: floorY))
        floor.anchorPoint = .zero
        world.addChild(floor)

        buildSign()
        buildClock()
        buildGuard()

        let hook = makeCircle(5, fill: Theme.iron, line: 0)
        hook.position = CGPoint(x: size.width * 0.8, y: floorY + size.height * 0.4)
        world.addChild(hook)
        key.position = CGPoint(x: hook.position.x + 6, y: hook.position.y - 26)
        key.zRotation = -.pi / 2.4
        world.addChild(key)
        key.run(.repeatForever(.sequence([.rotate(byAngle: 0.08, duration: 0.9), .rotate(byAngle: -0.08, duration: 0.9)])))

        buildBars()
    }

    private func buildSign() {
        let board = makeBox(CGSize(width: 190, height: 44), radius: 6, fill: .white, stroke: Theme.red, line: 4)
        let text = makeLabel("NO PHOTOGRAPHY", size: 17, color: Theme.red)
        sign.addChild(board)
        sign.addChild(text)
        sign.position = CGPoint(x: size.width / 2, y: playTop - 50)
        world.addChild(sign)
    }

    private func buildClock() {
        let clock = makeCircle(22, fill: .white, line: 3)
        clock.position = CGPoint(x: size.width * 0.2, y: playTop - 120)
        for (length, angle) in [(CGFloat(14), CGFloat.pi / 2), (CGFloat(10), 0)] {
            let path = CGMutablePath()
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: cos(angle) * length, y: sin(angle) * length))
            let hand = SKShapeNode(path: path)
            hand.strokeColor = Theme.ink
            hand.lineWidth = 2.5
            clock.addChild(hand)
        }
        world.addChild(clock)
    }

    private func buildGuard() {
        let deskTop = floorY + 70
        let body = makeBox(CGSize(width: 64, height: 70), radius: 16, fill: UIColor(red: 0.22, green: 0.3, blue: 0.5, alpha: 1), line: 3)
        body.position = CGPoint(x: 0, y: deskTop - 10)
        sleepingGuard.addChild(body)
        let head = makeCircle(22, fill: Theme.skin, line: 3)
        head.position = CGPoint(x: 12, y: deskTop + 14)
        sleepingGuard.addChild(head)
        let cap = makeBox(CGSize(width: 44, height: 16), radius: 4, fill: UIColor(red: 0.16, green: 0.22, blue: 0.4, alpha: 1), line: 3)
        cap.position = CGPoint(x: 10, y: deskTop + 32)
        cap.zRotation = 0.35
        sleepingGuard.addChild(cap)
        let desk = makeBox(CGSize(width: 150, height: 70), radius: 4, fill: UIColor(red: 0.5, green: 0.33, blue: 0.2, alpha: 1), line: 3)
        desk.position = CGPoint(x: 10, y: floorY + 35)
        sleepingGuard.addChild(desk)
        sleepingGuard.position = CGPoint(x: size.width * 0.27, y: 0)
        world.addChild(sleepingGuard)

        let snore = SKAction.run { [weak self] in
            guard let self else { return }
            let z = makeLabel("z", size: CGFloat.random(in: 16...24), color: Theme.ink, font: Theme.bold)
            z.position = CGPoint(x: self.sleepingGuard.position.x + 30, y: deskTop + 40)
            self.world.addChild(z)
            z.run(.sequence([
                .group([.moveBy(x: 24, y: 50, duration: 1.6), .fadeOut(withDuration: 1.6)]),
                .removeFromParent(),
            ]))
        }
        run(.repeatForever(.sequence([snore, .wait(forDuration: 0.7)])))
    }

    private func buildBars() {
        bars.zPosition = 50
        world.addChild(bars)
        door.zPosition = 51
        world.addChild(door)

        let barHeight = size.height
        for x in stride(from: CGFloat(22), to: size.width, by: 50) {
            let bar = SKSpriteNode(color: Theme.iron, size: CGSize(width: 12, height: barHeight))
            bar.anchorPoint = CGPoint(x: 0.5, y: 0)
            bar.position = CGPoint(x: x, y: 0)
            if abs(x - size.width / 2) < doorHalfWidth { door.addChild(bar) } else { bars.addChild(bar) }
        }
        for y in [size.height * 0.22, size.height * 0.82] {
            let cross = SKSpriteNode(color: Theme.iron, size: CGSize(width: size.width, height: 12))
            cross.position = CGPoint(x: size.width / 2, y: y)
            bars.addChild(cross)
        }

        let box = makeBox(CGSize(width: 48, height: 58), radius: 6, fill: UIColor(red: 0.42, green: 0.36, blue: 0.22, alpha: 1), line: 3)
        let keyhole = makeCircle(6, fill: Theme.ink, line: 0)
        keyhole.position = CGPoint(x: 0, y: 6)
        let slot = SKSpriteNode(color: Theme.ink, size: CGSize(width: 4, height: 14))
        slot.position = CGPoint(x: 0, y: -6)
        lock.addChild(box)
        lock.addChild(keyhole)
        lock.addChild(slot)
        lock.position = CGPoint(x: size.width / 2, y: size.height * 0.5)
        door.addChild(lock)
    }

    // MARK: Play

    override func levelDidBegin() {
        InputHub.shared.onScreenshot = { [weak self] in self?.photographed() }
    }

    override func levelWillExit() {
        InputHub.shared.onScreenshot = nil
    }

    override func levelTouchBegan(_ point: CGPoint, touch: UITouch) {
        guard !copying else { return }
        if key.calculateAccumulatedFrame().insetBy(dx: -30, dy: -30).contains(point) {
            reachForKey()
        } else if lock.calculateAccumulatedFrame().insetBy(dx: -20, dy: -20).contains(point) {
            noteFail()
            Haptics.tap(.medium)
            quip("Locked. Obviously.", at: point)
        } else if sleepingGuard.calculateAccumulatedFrame().contains(point) {
            quip("Let sleeping guards lie.", at: point)
        } else if sign.calculateAccumulatedFrame().contains(point) {
            quip("Says who?", at: point, color: Theme.red)
        } else {
            Haptics.tap(.heavy)
            quip("*rattle rattle*", at: point, size: 18)
            bars.run(.sequence([.moveBy(x: 3, y: 0, duration: 0.03), .moveBy(x: -6, y: 0, duration: 0.05), .moveBy(x: 3, y: 0, duration: 0.03)]))
        }
    }

    /// An arm reaches out from the bottom of the screen and stops well short of the key.
    private func reachForKey() {
        guard !reaching else { return }
        reaching = true
        noteFail()

        let start = CGPoint(x: size.width / 2 + 30, y: -20)
        let full = CGVector(dx: key.position.x - start.x, dy: key.position.y - start.y)
        let reach: CGFloat = 0.55
        let arm = SKShapeNode()
        arm.strokeColor = Theme.skin
        arm.lineWidth = 26
        arm.lineCap = .round
        arm.zPosition = 60
        let hand = makeCircle(17, fill: Theme.skin, line: 3)
        hand.zPosition = 61
        world.addChild(arm)
        world.addChild(hand)

        func setReach(_ t: CGFloat) {
            let end = CGPoint(x: start.x + full.dx * reach * t, y: start.y + full.dy * reach * t)
            let path = CGMutablePath()
            path.move(to: start)
            path.addLine(to: end)
            arm.path = path
            hand.position = end
        }
        setReach(0)

        let extend = SKAction.customAction(withDuration: 0.35) { _, time in setReach(time / 0.35) }
        let wiggle = SKAction.sequence([.moveBy(x: 0, y: 6, duration: 0.08), .moveBy(x: 0, y: -6, duration: 0.08)])
        let retract = SKAction.customAction(withDuration: 0.3) { _, time in setReach(1 - time / 0.3) }
        let say = SKAction.run { [weak self] in
            guard let self else { return }
            Haptics.tap(.rigid)
            self.quip("Out of reach, genius.", at: CGPoint(x: self.size.width / 2, y: self.size.height * 0.62))
        }
        hand.run(.sequence([.wait(forDuration: 0.35), .repeat(wiggle, count: 3)]))
        let cleanUp = SKAction.run { [weak self] in
            hand.removeFromParent()
            arm.removeFromParent()
            self?.reaching = false
        }
        arm.run(.sequence([extend, say, .wait(forDuration: 0.5), retract, cleanUp]))
    }

    /// The player took a screenshot: print a copy of the key and walk out.
    private func photographed() {
        guard isPlaying, !copying else { return }
        copying = true
        Haptics.tap(.heavy)

        let flash = SKSpriteNode(color: .white, size: size)
        flash.anchorPoint = .zero
        flash.zPosition = 700
        addChild(flash)
        flash.run(.sequence([.fadeOut(withDuration: 0.5), .removeFromParent()]))

        let photo = makeBox(CGSize(width: 110, height: 130), radius: 4, fill: .white, line: 3)
        let picture = makeBox(CGSize(width: 90, height: 90), radius: 2, fill: Theme.stone, line: 0)
        picture.position = CGPoint(x: 0, y: 12)
        let copy = makeKey()
        copy.setScale(0.9)
        picture.addChild(copy)
        photo.addChild(picture)
        photo.position = CGPoint(x: size.width / 2, y: size.height * 0.3)
        photo.zPosition = 600
        photo.setScale(0.2)
        photo.zRotation = 0.15
        addChild(photo)

        quip("*click* Printed a copy.", at: CGPoint(x: size.width / 2, y: size.height * 0.68), color: Theme.green)

        let lockPoint = lock.position
        let unlock = SKAction.run { [weak self] in
            guard let self else { return }
            Haptics.tap(.medium)
            self.door.run(.moveBy(x: self.doorHalfWidth * 2 + 20, y: 0, duration: 0.6))
            self.solve(stamp: "ESCAPED!")
        }
        photo.run(.sequence([
            .scale(to: 1.1, duration: 0.25),
            .wait(forDuration: 0.6),
            .group([.move(to: lockPoint, duration: 0.45), .scale(to: 0.4, duration: 0.45), .rotate(toAngle: 0, duration: 0.45)]),
            unlock,
            .fadeOut(withDuration: 0.15),
            .removeFromParent(),
        ]))
    }
}
