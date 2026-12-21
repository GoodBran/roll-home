import SpriteKit

/// The quiet betrayals. Each twist level looks exactly like a normal level;
/// only the way the marble responds is different.
extension BoardScene {
    // MARK: Start and stop

    func twistDidStart() {
        let input = InputHub.shared
        switch level.twist {
        case .none:
            // Only level 1 shows the tutorial hand, and only until the first swipe.
            nextHintAt = index == 0 ? 0.8 : .infinity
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
                if near { self?.rollHome(after: 0.4, secondsPerCell: 0.09) }
            }
        case .snap:
            input.onScreenshot = { [weak self] in self?.strikeAPose() }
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
            UIDevice.current.isBatteryMonitoringEnabled = true
            observers.append(NotificationCenter.default.addObserver(forName: UIDevice.batteryStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.charged() }
            })
            marbleView?.mood = .asleep
        case .twins:
            marbleView?.mood = .asleep
        case .bigscreen:
            input.startMotion(for: self)
        case .fold:
            view?.isMultipleTouchEnabled = true
        case .flip, .mirror, .reverse, .turn, .spin, .lag, .step, .wrap, .liar, .dark, .runaway, .patient, .meta,
             .whoshome, .dice, .shadow, .arrows, .pillow, .peel:
            break
        }
        nextHintAt = 20
    }

    /// Lets go of only this scene's sensors; the next scene may already be using them.
    func twistDidEnd() {
        let input = InputHub.shared
        input.stopMotion(for: self)
        input.stopMic(for: self)
        input.stopProximity(for: self)
        if level.twist == .snap { input.onScreenshot = nil }
        if level.twist == .charge { UIDevice.current.isBatteryMonitoringEnabled = false }
        if level.twist == .fold { view?.isMultipleTouchEnabled = false }
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
        removeAction(forKey: "snore")
    }

    func twistUpdate(_ dt: TimeInterval) {
        let input = InputHub.shared
        if let darkness { darkness.position = marble.position }
        switch level.twist {
        case .tilt, .breeze:
            stepPhysics(CGFloat(dt))
            if level.twist == .breeze {
                // A soft whoosh each time a breath starts.
                let blowing = input.micLevel > 0.3 || (micDenied && holdStartedAt.map { elapsed - $0 > 0.4 } == true)
                if blowing, !wasBlowing { Sound.shared.play(.whoosh, volume: 0.6) }
                wasBlowing = blowing
            }
        case .sleepy:
            if asleep, input.isShaking { wakeUp() }
        case .patient:
            // Doing nothing is the answer, but only once you have tried doing something.
            if touchedOnce, holdStartedAt == nil, elapsed - lastTouchAt > 6 {
                rollHome(after: 0, secondsPerCell: 0.1)
            }
        case .facedown:
            faceDownFor = input.isFaceDown ? faceDownFor + dt : 0
            if faceDownFor > 0.5 { rollHome(after: 0.2, secondsPerCell: 0.07) }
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
        switch level.twist {
        case .shy:
            guard state == .ready, !autoSolving else { return }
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

    /// Where a swipe really sends the marble on the levels whose controls lie.
    func mapped(_ direction: Direction) -> Direction {
        switch level.twist {
        case .flip: return direction.step.dr != 0 ? direction.opposite : direction
        case .mirror: return direction.step.dc != 0 ? direction.opposite : direction
        case .reverse: return direction.opposite
        case .turn: return direction.clockwise
        case .spin:
            // Normal at first; the controls turn a quarter further after every move.
            var turned = direction
            for _ in 0..<(moves % 4) { turned = turned.clockwise }
            return turned
        default: return direction
        }
    }

    /// Returns true when the twist swallowed the swipe instead of sliding the marble.
    func twistHandledSwipe(_ direction: Direction) -> Bool {
        switch level.twist {
        case .none, .step, .wrap, .liar, .dark, .runaway,
             .twins, .whoshome, .dice, .shadow, .arrows, .pillow, .peel, .bigscreen, .fold:
            return false
        case .flip, .mirror, .reverse, .turn, .spin:
            slide(mapped(direction))
            return true
        case .lag:
            let previous = pendingSwipe
            pendingSwipe = direction
            if let previous { slide(previous) } else { squish() }
            return true
        case .tilt, .snap, .patient, .away, .facedown, .charge, .meta:
            squish()
            return true
        case .sleepy:
            guard asleep else { return false }
            squish()
            return true
        case .shy:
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

    /// The meta level: the restart button is the way home.
    func twistHandledRestart() -> Bool {
        guard level.twist == .meta else { return false }
        if state == .ready { rollHome(after: 0.25, secondsPerCell: 0.07) }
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

    // MARK: Rolling home by itself

    /// The twist was seen through: the clock stops, and the marble plays the solution by itself.
    func rollHome(after delay: TimeInterval, secondsPerCell: TimeInterval) {
        guard state == .ready, !autoSolving, let path = level.swipes(from: play) else { return }
        autoSolving = true
        if finishedAt == nil { finishedAt = elapsed }
        hiding = false
        marble.removeAllActions()
        marble.setScale(1)
        marble.alpha = 1
        marbleView?.mood = .awake
        hintNode?.removeFromParent()
        nextHintAt = .infinity
        run(.wait(forDuration: delay)) { [weak self] in self?.play(path[...], secondsPerCell: secondsPerCell) }
    }

    private func play(_ path: ArraySlice<Direction>, secondsPerCell: TimeInterval) {
        guard let direction = path.first else { return }
        Haptics.tap(.soft)
        slide(direction, secondsPerCell: secondsPerCell) { [weak self] in
            self?.run(.wait(forDuration: 0.25)) { self?.play(path.dropFirst(), secondsPerCell: secondsPerCell) }
        }
    }

    // MARK: Snap, away, charge

    /// A screenshot: a camera flash, a happy face for the photo, then home.
    private func strikeAPose() {
        guard state == .ready, !autoSolving else { return }
        let flash = SKSpriteNode(color: .white, size: size)
        flash.anchorPoint = .zero
        flash.zPosition = 900
        addChild(flash)
        flash.run(.sequence([.fadeOut(withDuration: 0.45), .removeFromParent()]))
        Sound.shared.play(.pop)
        marbleView?.mood = .happy
        finishedAt = elapsed
        run(.wait(forDuration: 0.9)) { [weak self] in self?.rollHome(after: 0, secondsPerCell: 0.07) }
    }

    private func leftTheRoom() {
        guard state == .ready, !autoSolving else { return }
        wentAway = true
        finishedAt = elapsed
    }

    /// Back from the home screen: the marble has already made its way home.
    private func cameBack() {
        guard wentAway, state == .ready else { return }
        wentAway = false
        autoSolving = true
        hintNode?.removeFromParent()
        marble.removeAllActions()
        marble.position = point(currentHole)
        marble.alpha = 1
        marble.setScale(1)
        run(.wait(forDuration: 0.5)) { [weak self] in self?.dropIntoHole() }
    }

    /// A charger went in (or came out): the marble wakes up full of beans.
    private func charged() {
        guard state == .ready, !autoSolving else { return }
        let bolt = symbolSprite("bolt.fill", size: 26, color: Palette.star)
        bolt.position = CGPoint(x: marble.position.x, y: marble.position.y + marbleRadius * 2.2)
        bolt.zPosition = 40
        bolt.setScale(0)
        boardLayer.addChild(bolt)
        bolt.run(.sequence([.scale(to: 1.3, duration: 0.15), .scale(to: 1, duration: 0.1), .wait(forDuration: 0.5), .fadeOut(withDuration: 0.2), .removeFromParent()]))
        Sound.shared.play(.boing, volume: 0.8)
        Haptics.tap(.rigid)
        marbleView?.mood = .surprised
        rollHome(after: 0.7, secondsPerCell: 0.06)
    }

    /// No charger to hand? Holding a finger down for four seconds charges the marble too.
    private func updateChargeHold() {
        guard let held = holdStartedAt, state == .ready, !autoSolving else { return }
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

    func stepPhysics(_ dt: CGFloat) {
        let substeps = 4
        let h = dt / CGFloat(substeps)
        let input = InputHub.shared
        for _ in 0..<substeps {
            var force = CGVector.zero
            var damping: CGFloat
            if level.twist == .tilt {
                let g = input.gravity
                force = CGVector(dx: g.dx * 1500, dy: g.dy * 1500)
                damping = 0.45
            } else {
                // The board slopes down; blowing pushes the marble back up.
                var blow = input.micLevel
                if micDenied, let held = holdStartedAt, elapsed - held > 0.4 { blow = 0.9 }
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
        if freePos.distance(to: point(level.hole)) < cell * 0.33 {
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
        let bounce: CGFloat = 0.2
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
        hintNode?.removeFromParent()
        nextHintAt = .infinity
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

    // MARK: Hints

    /// A normal-looking tutorial hand or phone badge. It just happens to demonstrate
    /// something you would never expect a puzzle game to ask for.
    func showHint() {
        switch level.twist {
        case .none:
            guard moves == 0 else { nextHintAt = .infinity; return }
            nextHintAt = elapsed + 2.6
        case .sleepy:
            guard asleep else { nextHintAt = .infinity; return }
            nextHintAt = elapsed + 12
        default:
            guard !autoSolving else { nextHintAt = .infinity; return }
            nextHintAt = elapsed + 12
        }

        hintNode?.removeFromParent()
        let node = SKNode()
        node.zPosition = 500
        addChild(node)
        hintNode = node
        if level.twist != .none { Sound.shared.play(.pop, volume: 0.4) }
        let color = Palette.text.withAlphaComponent(0.85)
        // Phone hints sit on a soft white disc over the lower part of the board.
        let badgeSpot = CGPoint(x: size.width / 2, y: gridRect.minY + min(gridRect.height * 0.2, 120))
        func badge(_ symbol: String, seconds: TimeInterval, _ motion: SKAction) {
            let disc = SKShapeNode(circleOfRadius: 46)
            disc.fillColor = UIColor.white.withAlphaComponent(0.94)
            disc.strokeColor = .clear
            disc.position = badgeSpot
            disc.alpha = 0
            node.addChild(disc)
            disc.run(.sequence([.fadeIn(withDuration: 0.2), .wait(forDuration: seconds), .fadeOut(withDuration: 0.25), .removeFromParent()]))
            let icon = symbolSprite(symbol, size: 42, color: color)
            icon.position = badgeSpot
            icon.alpha = 0
            node.addChild(icon)
            icon.run(.sequence([.fadeIn(withDuration: 0.2), motion, .fadeOut(withDuration: 0.25), .removeFromParent()]))
        }
        let rock = SKAction.sequence([.rotate(toAngle: 0.45, duration: 0.4), .rotate(toAngle: -0.45, duration: 0.7), .rotate(toAngle: 0, duration: 0.4)])
        let pulse = SKAction.repeat(.sequence([.scale(to: 1.18, duration: 0.25), .scale(to: 1, duration: 0.25)]), count: 3)

        // Demonstrate the swipe that makes the real solution's next move. On a twist
        // level that is a swipe the hand performs with a straight face.
        func swipeHand(_ next: Direction) {
            let swipe = [Direction.up, .down, .left, .right].first { mapped($0) == next } ?? next
            let hand = symbolSprite("hand.point.up.left.fill", size: 38, color: color)
            hand.position = CGPoint(x: marble.position.x + 18, y: max(marble.position.y - 34, safe.bottom + 24))
            hand.alpha = 0
            node.addChild(hand)
            let move = SKAction.moveBy(
                x: CGFloat(swipe.step.dc) * cellSize.width * 2.4,
                y: CGFloat(-swipe.step.dr) * cellSize.height * 2.4,
                duration: 0.7
            )
            move.timingMode = .easeInEaseOut
            hand.run(.sequence([.fadeIn(withDuration: 0.2), move, .fadeOut(withDuration: 0.25), .removeFromParent()]))
        }
        let firstAction = level.solution(from: play)?.first

        switch level.twist {
        case .none, .flip, .mirror, .reverse, .turn, .spin, .lag, .step, .wrap, .liar, .dark, .runaway,
             .twins, .whoshome, .dice, .shadow, .arrows, .pillow:
            if let next = firstAction?.direction { swipeHand(next) }
        case .peel:
            guard !play.peeled, let curl = curlNode else {
                if let next = firstAction?.direction { swipeHand(next) }
                return
            }
            // A hand lifting the corner of the board.
            let corner = boardLayer.convert(curl.position, to: self)
            let hand = symbolSprite("hand.point.up.left.fill", size: 38, color: color)
            hand.position = CGPoint(x: corner.x - 22, y: corner.y + 6)
            hand.alpha = 0
            node.addChild(hand)
            let drag = SKAction.moveBy(x: -cellSize.width * 2, y: cellSize.height * 2, duration: 0.7)
            drag.timingMode = .easeInEaseOut
            hand.run(.sequence([.fadeIn(withDuration: 0.2), drag, .fadeOut(withDuration: 0.25), .removeFromParent()]))
        case .fold:
            guard firstAction == .fold else {
                if let next = firstAction?.direction { swipeHand(next) }
                return
            }
            // Two fingers pinching the board together.
            let middle = CGPoint(x: size.width / 2, y: gridRect.midY)
            for side in [1.0, -1.0] as [CGFloat] {
                let finger = symbolSprite("hand.point.up.left.fill", size: 34, color: color)
                finger.zRotation = side > 0 ? .pi : 0
                finger.position = CGPoint(x: middle.x + 20 * side, y: middle.y + 150 * side)
                finger.alpha = 0
                node.addChild(finger)
                let pinch = SKAction.moveBy(x: 0, y: -100 * side, duration: 0.7)
                pinch.timingMode = .easeInEaseOut
                finger.run(.sequence([.fadeIn(withDuration: 0.2), pinch, .fadeOut(withDuration: 0.25), .removeFromParent()]))
            }
        case .bigscreen:
            if boardAngle == 0 {
                badge("iphone", seconds: 1.6, .sequence([.rotate(toAngle: -.pi / 2, duration: 0.7), .wait(forDuration: 0.5), .rotate(toAngle: 0, duration: 0.4)]))
            } else if let next = firstAction?.direction {
                swipeHand(next)
            }
        case .tilt:
            badge("iphone", seconds: 1.5, rock)
        case .sleepy:
            let shake = SKAction.sequence([.moveBy(x: 9, y: 0, duration: 0.05), .moveBy(x: -18, y: 0, duration: 0.08), .moveBy(x: 9, y: 0, duration: 0.05)])
            badge("iphone.radiowaves.left.and.right", seconds: 1.1, .repeat(shake, count: 6))
        case .upside:
            badge("iphone", seconds: 1.6, .sequence([.rotate(toAngle: .pi, duration: 0.8), .wait(forDuration: 0.4), .rotate(toAngle: 0, duration: 0.4)]))
        case .facedown:
            badge("iphone", seconds: 1.5, .sequence([.scaleY(to: 0.08, duration: 0.5), .wait(forDuration: 0.5), .scaleY(to: 1, duration: 0.5)]))
        case .snap:
            badge("camera.viewfinder", seconds: 1.4, .repeat(.sequence([.fadeAlpha(to: 0.3, duration: 0.12), .fadeAlpha(to: 1, duration: 0.12)]), count: 3))
        case .patient:
            badge("hourglass", seconds: 1.6, .sequence([.rotate(byAngle: .pi, duration: 0.5), .wait(forDuration: 0.6), .rotate(byAngle: .pi, duration: 0.5)]))
        case .away:
            badge("house.fill", seconds: 1.4, pulse)
        case .charge:
            badge("battery.100percent.bolt", seconds: 1.4, pulse)
        case .meta:
            guard let restart = restartButton else { return }
            let hand = symbolSprite("hand.point.up.left.fill", size: 38, color: color)
            hand.position = CGPoint(x: restart.position.x + 14, y: restart.position.y - 60)
            hand.alpha = 0
            node.addChild(hand)
            let tap = SKAction.sequence([.moveBy(x: -4, y: 30, duration: 0.35), .scale(to: 0.85, duration: 0.08), .scale(to: 1, duration: 0.1), .moveBy(x: 4, y: -30, duration: 0.3)])
            hand.run(.sequence([.fadeIn(withDuration: 0.2), .repeat(tap, count: 2), .fadeOut(withDuration: 0.25), .removeFromParent()]))
        case .breeze:
            for i in 0..<3 {
                let wind = symbolSprite("wind", size: 30, color: color)
                wind.zRotation = .pi / 2
                wind.position = CGPoint(x: size.width / 2, y: safe.bottom + 10)
                wind.alpha = 0
                node.addChild(wind)
                wind.run(.sequence([
                    .wait(forDuration: Double(i) * 0.35),
                    .group([.fadeIn(withDuration: 0.2), .moveBy(x: 0, y: 70, duration: 0.8)]),
                    .fadeOut(withDuration: 0.2), .removeFromParent(),
                ]))
            }
        case .shy:
            let hand = symbolSprite("hand.raised.fill", size: 54, color: color)
            hand.position = CGPoint(x: size.width / 2, y: size.height + 40)
            node.addChild(hand)
            let cover = SKAction.moveTo(y: size.height - 70, duration: 0.5)
            cover.timingMode = .easeOut
            hand.run(.sequence([cover, .wait(forDuration: 0.9), .moveTo(y: size.height + 40, duration: 0.4), .removeFromParent()]))
        }
    }
}
