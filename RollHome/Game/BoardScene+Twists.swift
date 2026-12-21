import SpriteKit

/// The quiet betrayals. Each twist level looks exactly like a normal level;
/// only the way the marble responds is different.
extension BoardScene {
    // MARK: Start and stop

    func twistDidStart() {
        let input = InputHub.shared
        switch level.twist {
        case .none:
            return
        case .tilt:
            input.startMotion(for: self)
            freePos = point(level.start)
        case .breeze:
            freePos = point(level.start)
            onGround = true
            input.startMic(for: self) { [weak self] listening in
                if !listening { self?.micDenied = true }
            }
        case .sleepy:
            asleep = true
            input.startMotion(for: self)
            startSnoring()
        case .shy:
            input.startProximity(for: self) { [weak self] near in
                if near { self?.unlockControls() }
            }
        case .snap:
            observers.append(NotificationCenter.default.addObserver(forName: UIApplication.userDidTakeScreenshotNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.strikeAPose() }
            })
        case .away:
            let center = NotificationCenter.default
            observers.append(center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.leftTheRoom() }
            })
            observers.append(center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.cameBack() }
            })
        case .upside:
            input.startMotion(for: self)
            // The only clue: the marble's face is upside down.
            marbleView?.zRotation = .pi
        case .facedown:
            input.startMotion(for: self)
        case .charge:
            input.startBattery(for: self)
            observers.append(NotificationCenter.default.addObserver(forName: UIDevice.batteryStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.charged() }
            })
            marbleView?.mood = .asleep
        case .twins:
            marbleView?.mood = .asleep
        case .bigscreen:
            input.startMotion(for: self)
        case .fold, .flip, .mirror, .reverse, .turn, .spin, .lag, .step, .wrap, .liar, .dark, .runaway, .patient, .meta,
             .whoshome, .dice, .shadow, .arrows, .pillow, .peel:
            break
        }
    }

    /// Lets go of only this scene's sensors; the next scene may already be using them.
    func twistDidEnd() {
        let input = InputHub.shared
        input.stopMotion(for: self)
        input.stopMic(for: self)
        input.stopProximity(for: self)
        if level.twist == .charge { input.stopBattery(for: self) }
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
        removeAction(forKey: "snore")
    }

    func twistUpdate(_ dt: TimeInterval) {
        if level.twist.needsUnlock && !locked { return }
        let input = InputHub.shared
        switch level.twist {
        case .tilt:
            stepPhysics(CGFloat(dt), blow: 0)
        case .breeze:
            // Sample the mic once. The visible gust and the force should always agree.
            let held = micDenied && holdStartedAt.map { elapsed - $0 > 0.4 } == true
            let blow = held ? 0.9 : input.micLevel
            let blowing = blow > 0.3
            if blowing, !wasBlowing {
                Sound.shared.play(.whoosh, volume: 0.6)
                if !UIAccessibility.isReduceMotionEnabled { gust() }
            }
            wasBlowing = blowing
            stepPhysics(CGFloat(dt), blow: blow)
        case .sleepy:
            if asleep, input.isShaking { wakeUp() }
        case .patient:
            // Doing nothing is the answer, but only once you have tried doing something.
            if touchedOnce, holdStartedAt == nil, elapsed - lastTouchAt > 6 {
                unlockControls()
            }
        case .facedown:
            faceDownFor = input.isFaceDown ? faceDownFor + dt : 0
            if faceDownFor > 0.5 { unlockControls() }
        case .charge:
            updateChargeHold()
        case .bigscreen:
            updateSideways(dt)
        default:
            break
        }
    }

    // MARK: Touches and swipes

    func twistTouchBegan(_ point: CGPoint) {
        holdStartedAt = elapsed
        guard locked else { return }
        switch level.twist {
        case .shy:
            guard state == .ready else { return }
            hiding = true
            marble.removeAction(forKey: "peek")
            marble.run(.group([.scale(to: 0.45, duration: 0.12), .fadeAlpha(to: 0.5, duration: 0.12)]), withKey: "hide")
            marbleView?.mood = .shy
            Sound.shared.play(.eep, volume: 0.55)
            Haptics.tap(.soft)
        case .patient:
            touchedOnce = true
            lastTouchAt = elapsed
        default:
            break
        }
    }

    func twistTouchEnded() {
        holdStartedAt = nil
        lastTouchAt = elapsed
        chargeMeter?.removeFromParent()
        chargeMeter = nil
        guard hiding else { return }
        hiding = false
        marble.run(.sequence([
            .wait(forDuration: 0.6),
            .group([.scale(to: 1, duration: 0.25), .fadeAlpha(to: 1, duration: 0.25)]),
            .run { [weak self] in self?.marbleView?.mood = .awake },
        ]), withKey: "peek")
    }

    /// Returns true when the twist swallowed the swipe instead of sliding the marble.
    func twistHandledSwipe(_ direction: Direction) -> Bool {
        switch level.twist {
        case .none, .step, .wrap, .liar, .dark, .runaway, .flip, .mirror, .reverse, .turn, .spin,
             .twins, .whoshome, .dice, .shadow, .arrows, .pillow, .peel, .bigscreen, .fold:
            return false
        case .lag:
            let previous = pendingSwipe
            pendingSwipe = direction
            // The queued swipe can strand the marble even if this input only wobbles it.
            scheduleRouteCheck()
            if let previous {
                slide(previous)
            } else {
                // The first swipe loads the marble. It counts toward the extra move in par.
                moves += 1
                squish()
            }
            return true
        case .shy, .snap, .patient, .away, .facedown, .charge, .meta:
            guard locked else { return false }
            if level.twist != .shy { squish() }
            return true
        case .tilt:
            squish()
            return true
        case .sleepy:
            guard asleep else { return false }
            squish()
            return true
        case .breeze:
            breezeSwipe(direction)
            return true
        case .upside:
            guard InputHub.shared.isUpsideDown else {
                squish()
                return true
            }
            slide(direction)
            return true
        }
    }

    /// The first restart is the key. Later taps restart normally.
    func twistHandledRestart() -> Bool {
        guard level.twist == .meta, locked else { return false }
        unlockControls()
        return true
    }

    func squish() {
        marble.run(.sequence([.scaleX(to: 1.12, y: 0.88, duration: 0.06), .scale(to: 1, duration: 0.1)]))
        Sound.shared.play(.squish, volume: 0.7)
        Haptics.tap(.soft)
        squishes += 1
        if squishes >= 25 { Badges.unlock(.stubborn) }
    }

    /// A knock when the free-rolling marble hits a wall hard enough to hear.
    func impact(_ speed: CGFloat, horizontal: Bool) {
        guard speed > 260, elapsed - lastKnockAt > 0.12 else { return }
        lastKnockAt = elapsed
        Sound.shared.play(.knock, volume: Float(min(speed / 900, 1)) * 0.8)
        marbleView?.squash(horizontal: horizontal)
    }

    /// Stop listening as soon as the trick works. The clock keeps running until the final roll.
    private func unlockControls() {
        guard locked, state == .ready, finishedAt == nil else { return }
        locked = false
        twistDidEnd()
        clearHintArtwork()
        chargeMeter?.removeFromParent()
        chargeMeter = nil
        hiding = false
        marble.removeAllActions()
        marble.setScale(1)
        marble.alpha = 1
        marbleView?.mood = .awake
        signal(at: marble.position)
        Haptics.tap(.rigid)
        Sound.shared.play(.boing, volume: 0.7)
    }

    func signal(at position: CGPoint) {
        let ring = SKShapeNode(circleOfRadius: marbleRadius * 1.2)
        ring.position = position
        ring.strokeColor = Palette.star
        ring.lineWidth = 3
        ring.zPosition = 35
        boardLayer.addChild(ring)
        let expand = UIAccessibility.isReduceMotionEnabled ? SKAction.wait(forDuration: 0.45)
            : SKAction.scale(to: 1.75, duration: 0.45)
        ring.run(.sequence([.group([expand, .fadeOut(withDuration: 0.45)]), .removeFromParent()]))
    }

    // MARK: Snap, away, charge

    /// A screenshot: a camera flash, then control passes to the player.
    private func strikeAPose() {
        guard locked, state == .ready, finishedAt == nil else { return }
        let flash = SKSpriteNode(color: .white, size: size)
        flash.anchorPoint = .zero
        flash.zPosition = 900
        addChild(flash)
        flash.run(.sequence([.fadeOut(withDuration: 0.45), .removeFromParent()]))
        unlockControls()
    }

    private func leftTheRoom() {
        if locked, state == .ready { wentAway = true }
    }

    private func cameBack() {
        if wentAway { unlockControls() }
    }

    /// A charger went in (or came out): the marble wakes up full of beans.
    private func charged() {
        guard state == .ready, locked else { return }
        let bolt = symbolSprite("bolt.fill", size: 26, color: Palette.star)
        bolt.position = CGPoint(x: marble.position.x, y: marble.position.y + marbleRadius * 2.2)
        bolt.zPosition = 40
        bolt.setScale(0)
        boardLayer.addChild(bolt)
        bolt.run(.sequence([.scale(to: 1.3, duration: 0.15), .scale(to: 1, duration: 0.1), .wait(forDuration: 0.5), .fadeOut(withDuration: 0.2), .removeFromParent()]))
        unlockControls()
    }

    /// No charger to hand? Holding a finger down for four seconds charges the marble too.
    private func updateChargeHold() {
        guard let held = holdStartedAt, state == .ready, locked else { return }
        let progress = CGFloat(min((elapsed - held - 0.6) / 3.4, 1))
        guard progress > 0 else { return }
        if chargeMeter == nil {
            let meter = SKNode()
            meter.zPosition = 40
            let shell = SKShapeNode(rectOf: CGSize(width: 34, height: 16), cornerRadius: 4)
            shell.strokeColor = Palette.text
            shell.lineWidth = 2
            shell.fillColor = Palette.tile
            meter.addChild(shell)
            let tip = SKShapeNode(rectOf: CGSize(width: 3, height: 7), cornerRadius: 1)
            tip.fillColor = Palette.text
            tip.strokeColor = .clear
            tip.position = CGPoint(x: 19, y: 0)
            meter.addChild(tip)
            let fill = SKSpriteNode(color: Palette.accent, size: CGSize(width: 28, height: 10))
            fill.anchorPoint = CGPoint(x: 0, y: 0.5)
            fill.position = CGPoint(x: -14, y: 0)
            fill.name = "fill"
            meter.addChild(fill)
            boardLayer.addChild(meter)
            chargeMeter = meter
        }
        chargeMeter?.position = CGPoint(x: marble.position.x, y: marble.position.y + marbleRadius * 2)
        chargeMeter?.childNode(withName: "fill")?.xScale = progress
        if progress >= 1 {
            chargeMeter?.removeFromParent()
            chargeMeter = nil
            charged()
        }
    }

    // MARK: Tilt and breeze: a marble that rolls freely

    private func breezeSwipe(_ direction: Direction) {
        guard onGround else {
            squish()
            return
        }
        moves += 1
        switch direction {
        case .left: freeVel.dx = -760
        case .right: freeVel.dx = 760
        case .up: freeVel.dy = 400
        case .down: squish()
        }
    }

    /// A few short wind lines make it clear that a breath registered, even on mute.
    private func gust() {
        for i in -1...1 {
            let length = cell * (i == 0 ? 0.7 : 0.45)
            let streak = SKShapeNode(rectOf: CGSize(width: 3, height: length), cornerRadius: 1.5)
            streak.fillColor = UIColor.white.withAlphaComponent(0.85)
            streak.strokeColor = .clear
            streak.position = CGPoint(x: freePos.x + CGFloat(i) * cell * 0.36, y: freePos.y)
            streak.zPosition = 16
            boardLayer.addChild(streak)
            let rise = SKAction.moveBy(x: 0, y: length * 2, duration: 0.35)
            rise.timingMode = .easeOut
            streak.run(.sequence([.group([rise, .fadeOut(withDuration: 0.35)]), .removeFromParent()]))
        }
    }

    private func stepPhysics(_ dt: CGFloat, blow: CGFloat) {
        let substeps = 4
        let h = dt / CGFloat(substeps)
        let gravity = level.twist == .tilt ? InputHub.shared.gravity : .zero
        for _ in 0..<substeps {
            var force = CGVector.zero
            var damping: CGFloat
            if level.twist == .tilt {
                force = CGVector(dx: -gravity.dx * 1500, dy: gravity.dy * 1500)
                damping = 0.45
            } else {
                // The board slopes down; blowing pushes the marble back up.
                force.dy = -700
                if blow > 0.3 { force.dy += (blow - 0.3) / 0.7 * 2600 }
                if abs(freeVel.dx) < 60 {
                    force.dx += (nearestColumnX(freePos.x) - freePos.x) * 40 - freeVel.dx * 8
                }
                damping = 0.6
            }
            freeVel.dx += force.dx * h
            freeVel.dy += force.dy * h
            let keep = pow(damping, h)
            freeVel.dx *= keep
            freeVel.dy *= keep
            if level.twist == .breeze, onGround {
                // Rolling along the floor slows it, so a swipe ends a cell or two past a bush
                // instead of drifting back across the board.
                freeVel.dx *= pow(0.2, h)
            }
            let speed = hypot(freeVel.dx, freeVel.dy)
            if speed > 950 {
                freeVel.dx *= 950 / speed
                freeVel.dy *= 950 / speed
            }
            freePos.x += freeVel.dx * h
            freePos.y += freeVel.dy * h
            onGround = false
            collide()
        }
        marble.position = freePos
        let goal = point(level.hole)
        if level.twist == .breeze {
            // The updraft blows straight through the cup. Catch it on the way down.
            if !aboveCup, freePos.y > goal.y + marbleRadius {
                aboveCup = true
                signal(at: goal)
                Haptics.tap(.light)
            }
            if freePos.y < goal.y - marbleRadius { aboveCup = false }
            guard aboveCup, blow <= 0.3, freeVel.dy < 0 else { return }
        }
        if freePos.distance(to: goal) < cell * 0.33 {
            if finishedAt == nil { finishedAt = elapsed }
            dropIntoHole()
        }
    }

    private func nearestColumnX(_ x: CGFloat) -> CGFloat {
        let column = min(max(floor((x - gridRect.minX) / cellSize.width), 0), CGFloat(level.cols - 1))
        return gridRect.minX + (column + 0.5) * cellSize.width
    }

    private func collide() {
        let r = marbleRadius
        // A breeze marble barely rebounds: it should come to rest where a swipe sent it.
        let bounce: CGFloat = level.twist == .breeze ? 0.05 : 0.2
        if freePos.x - r < gridRect.minX { freePos.x = gridRect.minX + r; if freeVel.dx < 0 { impact(-freeVel.dx, horizontal: true); freeVel.dx *= -bounce } }
        if freePos.x + r > gridRect.maxX { freePos.x = gridRect.maxX - r; if freeVel.dx > 0 { impact(freeVel.dx, horizontal: true); freeVel.dx *= -bounce } }
        if freePos.y + r > gridRect.maxY { freePos.y = gridRect.maxY - r; if freeVel.dy > 0 { impact(freeVel.dy, horizontal: false); freeVel.dy *= -bounce } }
        if freePos.y - r < gridRect.minY {
            freePos.y = gridRect.minY + r
            if freeVel.dy < 0 { impact(-freeVel.dy, horizontal: false); freeVel.dy *= -bounce }
            onGround = true
        }
        for block in level.blocks {
            let rect = blockRect(block)
            let nearest = CGPoint(x: min(max(freePos.x, rect.minX), rect.maxX), y: min(max(freePos.y, rect.minY), rect.maxY))
            let dx = freePos.x - nearest.x
            let dy = freePos.y - nearest.y
            let distanceSquared = dx * dx + dy * dy
            guard distanceSquared < r * r else { continue }
            var normal: CGVector
            var depth: CGFloat
            if distanceSquared > 0.0001 {
                let distance = distanceSquared.squareRoot()
                normal = CGVector(dx: dx / distance, dy: dy / distance)
                depth = r - distance
            } else {
                // Centre is inside the block: push out along the shortest side.
                let pushes = [
                    (CGVector(dx: -1, dy: 0), freePos.x - rect.minX + r),
                    (CGVector(dx: 1, dy: 0), rect.maxX - freePos.x + r),
                    (CGVector(dx: 0, dy: -1), freePos.y - rect.minY + r),
                    (CGVector(dx: 0, dy: 1), rect.maxY - freePos.y + r),
                ]
                let best = pushes.min { $0.1 < $1.1 }!
                normal = best.0
                depth = best.1
            }
            freePos.x += normal.dx * depth
            freePos.y += normal.dy * depth
            let along = freeVel.dx * normal.dx + freeVel.dy * normal.dy
            if along < 0 {
                impact(-along, horizontal: abs(normal.dx) > abs(normal.dy))
                freeVel.dx -= normal.dx * along * (1 + bounce)
                freeVel.dy -= normal.dy * along * (1 + bounce)
            }
            if normal.dy > 0.6 { onGround = true }
        }
    }

    // MARK: Sleepy

    private func startSnoring() {
        marbleView?.mood = .asleep
        let snore = SKAction.run { [weak self] in
            guard let self, self.asleep else { return }
            Sound.shared.play(.snore, volume: 0.45)
            let z = TextNode("z", size: CGFloat.random(in: 13...17), weight: .bold, color: Palette.faintText)
            z.position = CGPoint(x: self.marble.position.x + self.marbleRadius * 0.7, y: self.marble.position.y + self.marbleRadius)
            z.zPosition = 30
            self.boardLayer.addChild(z)
            z.run(.sequence([
                .group([.moveBy(x: 14, y: 34, duration: 1.6), .sequence([.wait(forDuration: 0.8), .fadeOut(withDuration: 0.8)])]),
                .removeFromParent(),
            ]))
        }
        run(.repeatForever(.sequence([snore, .wait(forDuration: 2.6)])), withKey: "snore")
    }

    private func wakeUp() {
        asleep = false
        removeAction(forKey: "snore")
        clearHintArtwork()
        Haptics.tap(.rigid)
        Sound.shared.play(.boing, volume: 0.8)
        marbleView?.mood = .surprised
        marble.run(.sequence([
            .scale(to: 1.25, duration: 0.1), .scale(to: 1, duration: 0.15),
            .wait(forDuration: 0.5), .run { [weak self] in self?.marbleView?.mood = .awake },
        ]))
    }

    // MARK: Board decoration

    /// Breeze boards get faint downhill chevrons, a normal-looking "slope" tile.
    func decorateBoard() {
        guard level.twist == .breeze else { return }
        for r in 0..<level.rows where r % 2 == 0 {
            for c in 0..<level.cols where (c + r / 2) % 2 == 0 {
                let spot = Cell(c: c, r: r)
                guard level.isOpen(spot), spot != level.hole else { continue }
                let chevron = symbolSprite("chevron.compact.down", size: 16, color: Palette.blockEdge)
                chevron.alpha = 0.5
                chevron.position = point(spot)
                chevron.zPosition = 1
                boardLayer.addChild(chevron)
            }
        }
    }
}
