import SpriteKit

extension BoardScene {
    func scheduleSwipeLesson() {
        run(.sequence([.wait(forDuration: 1.8), .run { [weak self] in
            guard let self, self.state == .ready, self.finishedAt == nil else { return }
            self.demonstrate(self.nextAction)
        }]), withKey: "swipeLesson")
    }

    func scheduleRouteCheck() {
        checkRouteAt = elapsed + 4
    }

    private var nextAction: Action? {
        if trust.carrying { return .swipe(.up) }
        if level.trick == .rewind, !trust.opened {
            if moves == 3 { return .swipe(.left) }
            return Direction.allCases.first(where: { level.move(play, $0) != nil }).map(Action.swipe)
        }
        if level.trick == .deja, let from = trust.history.last, let to = trust.history.dropLast().last {
            return .swipe(from.heading(to: to))
        }
        guard level.countsMoves else { return nil }
        return level.hint(from: play, moves: moves, pending: pendingSwipe)
    }

    func clearHintArtwork() {
        hintNode?.removeFromParent()
        hintFooter?.removeFromParent()
    }

    func updateHints() {
        let offer = hints.offer(at: playTime)
        guard elapsed >= checkRouteAt || (offer != nil && hintFooter == nil),
              boardLayer.action(forKey: "turn") == nil else { return }
        if elapsed >= checkRouteAt {
            checkRouteAt = .infinity
            if nextAction == nil { showDeadEnd(); return }
        }
        guard let offer, hintFooter == nil, !Toast.showing else { return }
        showFooter(offer.rawValue, isClue: false)
    }

    func requestHint() {
        guard state == .ready, finishedAt == nil, !deadEndShown,
              boardLayer.action(forKey: "turn") == nil else { return }
        // A tap on the line of text just dismisses it.
        hintFooter?.removeFromParent()
        guard hints.offer(at: playTime) != nil else { return }
        let action = nextAction
        if level.countsMoves, action == nil { showDeadEnd(); return }
        guard let step = hints.request(at: playTime) else { return }
        Sound.shared.play(.pop, volume: 0.4)
        switch step {
        case .first: showFooter(currentClues.first, isClue: true)
        case .second: showFooter(currentClues.second, isClue: true)
        case .example: demonstrate(action)
        }
    }

    /// Once the player has figured out a special gesture, focus on the remaining puzzle.
    private var currentClues: (first: String, second: String) {
        if let trick = level.trick, trust.carrying || !trust.opened { return trick.clues }
        if !locked, !asleep {
            if let clues = level.control.clues {
                if level.twist == .whoshome { return level.twist.clues }
                // Once the gesture has worked, returning boards can hint at the route.
                if moves > 0, level.twist != .none, level.twist != .sleepy, !level.twist.needsUnlock {
                    return level.twist.returningClues
                }
                return clues
            }
            if level.twist.needsUnlock { return Twist.none.clues }
        }
        switch level.twist {
        case .peel where play.peeled, .fold where play.fold != 0,
             .sleepy where !asleep, .bigscreen where boardAngle != 0,
             .upside where InputHub.shared.isUpsideDown:
            return Twist.none.clues
        case .breeze where micDenied:
            return ("The air is still.", "Even a long touch has to end.")
        case .patient where !touchedOnce:
            return ("It needs an introduction.", "Have you said hello to the board?")
        default:
            let familiar = GameDirector.shared.levels.prefix(index).contains { $0.twist == level.twist }
            return familiar ? level.twist.returningClues : level.twist.clues
        }
    }

    /// The reserved strip below the tray stays clear of the marble and all playable tiles.
    private func showFooter(_ text: String, isClue: Bool) {
        let dark = chapter.isDark || level.twist == .dark
        let node = SKNode()
        node.position = CGPoint(x: size.width / 2, y: safe.bottom + 21)
        node.zPosition = 42
        let label = TextNode(text, size: 15, weight: isClue ? .semibold : .bold, color: titleInk)
        let maximum = size.width - 72
        if label.frame.width > maximum { label.setScale(maximum / label.frame.width) }
        let pill = SKShapeNode(rectOf: CGSize(width: label.frame.width + 54, height: 32), cornerRadius: 16)
        pill.fillColor = dark ? UIColor(hex: 0x383E60) : .white
        pill.strokeColor = titleInk.withAlphaComponent(0.12)
        node.addChild(pill)
        let bulb = symbolSprite(isClue ? "lightbulb.fill" : "lightbulb", size: 16,
                                color: isClue ? Palette.star : titleInk)
        bulb.position.x = -label.frame.width / 2 - 11
        label.position.x = 11
        node.addChild(bulb)
        node.addChild(label)
        node.alpha = 0
        addChild(node)
        hintFooter = node
        node.run(.fadeIn(withDuration: 0.2))
        if isClue {
            node.run(.sequence([.wait(forDuration: 7), .fadeOut(withDuration: 0.25), .removeFromParent()]))
        }
    }

    /// Only an impossible position gets an unsolicited restart cue. No hand or repeated reminders.
    private func showDeadEnd() {
        deadEndShown = true
        clearHintArtwork()
        guard let restart = restartButton else { return }
        let ring = SKShapeNode(circleOfRadius: 24)
        ring.strokeColor = Palette.marble
        ring.lineWidth = 2
        ring.zPosition = 42
        ring.position = restart.position
        addChild(ring)
        let expand = UIAccessibility.isReduceMotionEnabled ? SKAction.wait(forDuration: 1.5)
            : SKAction.scale(to: 1.45, duration: 1.5)
        ring.run(.sequence([.group([expand, .fadeOut(withDuration: 1.5)]), .removeFromParent()]))
    }

    /// Only the introductory swipe and a deliberate final request can show a gesture.
    func demonstrate(_ firstAction: Action?) {
        clearHintArtwork()
        let node = SKNode()
        node.zPosition = 500
        addChild(node)
        hintNode = node
        node.run(.sequence([.wait(forDuration: 3), .removeFromParent()]))
        let color = Palette.text.withAlphaComponent(0.85)
        let handColor = chapter.isDark || level.twist == .dark || BoardTheme.current == .night ? UIColor.white : color
        if level.twist == .meta, locked {
            guard let restart = restartButton else { return }
            let ring = SKShapeNode(circleOfRadius: 24)
            ring.strokeColor = Palette.marble
            ring.lineWidth = 2.5
            ring.position = restart.position
            node.addChild(ring)
            ring.run(.repeat(.sequence([
                .group([.scale(to: 1.45, duration: 0.8), .fadeOut(withDuration: 0.8)]),
                .scale(to: 1, duration: 0), .fadeIn(withDuration: 0),
            ]), count: 2))
            ring.run(.sequence([.wait(forDuration: 1.6), .removeFromParent()]))
            let hand = symbolSprite("hand.point.up.left.fill", size: 34, color: chapter.isDark || level.twist == .dark ? .white : color)
            hand.position = CGPoint(x: restart.position.x + 9, y: restart.position.y - 60)
            hand.alpha = 0
            node.addChild(hand)
            let tap = SKAction.sequence([.moveBy(x: -4, y: 30, duration: 0.35), .scale(to: 0.85, duration: 0.08), .scale(to: 1, duration: 0.1), .moveBy(x: 4, y: -30, duration: 0.3)])
            hand.run(.sequence([.fadeIn(withDuration: 0.2), .repeat(tap, count: 2), .fadeOut(withDuration: 0.25)]))
            return
        }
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

        // Project both ends through the board's rotation. Shift the entire gesture
        // inward near an edge, including swipes that deliberately point off the board.
        func swipeHand(_ swipe: Direction) {
            let rule = level.control
            var origin = rule.startsAtHole(after: moves) ? holeNode.position : marble.position
            let axis = CGVector(dx: CGFloat(swipe.step.dc), dy: CGFloat(-swipe.step.dr))
            if rule == .tap {
                origin = CGPoint(x: gridRect.midX + axis.dx * cell * 2, y: gridRect.midY + axis.dy * cell * 2)
            } else if rule == .pin {
                let finger = symbolSprite("hand.point.up.fill", size: 38, color: handColor)
                let ball = boardLayer.convert(marble.position, to: self)
                finger.position = CGPoint(x: ball.x + 4, y: ball.y - 19)
                node.addChild(finger)
                finger.run(.sequence([.wait(forDuration: 1.2), .fadeOut(withDuration: 0.2)]))
                origin = CGPoint(x: gridRect.midX, y: gridRect.midY + (marble.position.y > gridRect.midY ? -2 : 2) * cell)
            }
            let start = boardLayer.convert(origin, to: self)
            let precise = rule.startsAtHole(after: moves) || rule == .handoff
            let distance = rule == .tap ? 0 : min(110, cell * (precise ? 1 : 2))
            let end = boardLayer.convert(CGPoint(x: origin.x + axis.dx * distance,
                                                 y: origin.y + axis.dy * distance), to: self)
            let dx = end.x - start.x, dy = end.y - start.y
            let hand = symbolSprite("hand.point.up.left.fill", size: 38, color: handColor)
            hand.position = CGPoint(
                x: min(max(start.x + 18, 26 - min(0, dx)), size.width - 26 - max(0, dx)),
                y: min(max(start.y - 34, safe.bottom + 26 - min(0, dy)), size.height - safe.top - 78 - max(0, dy))
            )
            hand.alpha = 0
            node.addChild(hand)
            if rule == .tap {
                hand.run(.sequence([.fadeIn(withDuration: 0.2), pulse, .fadeOut(withDuration: 0.2)]))
                return
            }
            let move = SKAction.moveBy(x: dx, y: dy, duration: 0.7)
            move.timingMode = .easeInEaseOut
            let gesture = rule == .boomerang ? SKAction.sequence([move, move.reversed()]) : move
            hand.run(.sequence([.fadeIn(withDuration: 0.2), gesture, .fadeOut(withDuration: 0.25), .removeFromParent()]))
        }
        if level.twist.needsUnlock, !locked {
            if let next = firstAction?.direction { swipeHand(next) }
            return
        }
        if let trick = level.trick, trustExample(trick, on: node, color: handColor) { return }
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
            let hand = symbolSprite("hand.point.up.left.fill", size: 38, color: handColor)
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
                let finger = symbolSprite("hand.point.up.left.fill", size: 34, color: handColor)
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
            if !asleep, let next = firstAction?.direction { swipeHand(next); return }
            let shake = SKAction.sequence([.moveBy(x: 9, y: 0, duration: 0.05), .moveBy(x: -18, y: 0, duration: 0.08), .moveBy(x: 9, y: 0, duration: 0.05)])
            badge("iphone.radiowaves.left.and.right", seconds: 1.1, .repeat(shake, count: 6))
        case .upside:
            if InputHub.shared.isUpsideDown, let next = firstAction?.direction { swipeHand(next); return }
            badge("iphone", seconds: 1.6, .sequence([.rotate(toAngle: .pi, duration: 0.8), .wait(forDuration: 0.4), .rotate(toAngle: 0, duration: 0.4)]))
        case .facedown:
            badge("iphone", seconds: 1.5, .sequence([.scaleY(to: 0.08, duration: 0.5), .wait(forDuration: 0.5), .scaleY(to: 1, duration: 0.5)]))
        case .snap:
            badge("camera.viewfinder", seconds: 1.4, .repeat(.sequence([.fadeAlpha(to: 0.3, duration: 0.12), .fadeAlpha(to: 1, duration: 0.12)]), count: 3))
        case .patient:
            if touchedOnce {
                badge("hourglass", seconds: 1.6, .sequence([.rotate(byAngle: .pi, duration: 0.5), .wait(forDuration: 0.6), .rotate(byAngle: .pi, duration: 0.5)]))
            } else {
                badge("hand.tap.fill", seconds: 1.5, pulse)
            }
        case .away:
            badge("house.fill", seconds: 1.4, pulse)
        case .charge:
            badge("battery.100percent.bolt", seconds: 1.4, pulse)
        case .meta:
            break
        case .breeze:
            if micDenied {
                badge("hand.point.up.fill", seconds: 1.7, .sequence([
                    .scale(to: 0.8, duration: 0.18), .wait(forDuration: 1.3), .scale(to: 1, duration: 0.22),
                ]))
                return
            }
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
