import SpriteKit

extension BoardScene {
    /// A gesture captures its whole touch sequence, including the return stroke and lift.
    func trustBegan(_ point: CGPoint, touches: Set<UITouch>) -> Bool {
        guard let trick = level.trick else { return false }
        let fingers = touches.filter { $0.phase != .ended && $0.phase != .cancelled }
        if trust.capturing { return true }
        if fingers.count == 2, !trust.opened, trick == .lock || trick == .shrink {
            let pair = Array(fingers)
            trust.firstFinger = pair[0]
            let a = pair[0].location(in: boardLayer), b = pair[1].location(in: boardLayer)
            return beginPair(a,b)
        }
        let here = boardLayer.convert(point, from: self)
        if backButton?.hit(point, slop: 14) == true || restartButton?.hit(point, slop: 14) == true { return false }
        return beginTrustDrag(trick, here)
    }

    func trustTap(_ point: CGPoint) -> Bool {
        if level.trick == .flatten, point.distance(to: marble.position) < max(31, cell*0.78) {
            guard state == .ready else { return true }
            if elapsed - trust.lastTap < 0.36 {
                trust.lastTap = -1
                openTrust()
                marble.run(.scaleX(to: 1.25, y: 0.25, duration: 0.09), withKey: "flat")
            } else { trust.lastTap = elapsed }
            return true
        }
        if level.trick == .title {
            if let button = childNode(withName: "titlePlay"), button.hit(point, slop: 4) {
                pressPulse(button)
                signal(at: marble.position)
                return true
            }
            if childNode(withName: "titleLevels")?.hit(point, slop: 12) == true {
                GameDirector.shared.showLevelSelect()
                return true
            }
        }
        return false
    }

    func beginTrustDrag(_ trick: Trick, _ p: CGPoint) -> Bool {
        let near = max(31, cell * 0.78)
        let onBall = marble.position.distance(to: p) < near
        trust.last = p
        if trust.carrying {
            if onBall { trust.drag = .finish }
            else if let target = trust.finishPoint, p.distance(to: target) < 52 { signal(at: marble.position) }
            return trust.capturing
        }
        switch trick {
        case .stage where onBall:
            trust.drag = .stage
            marbleView?.mood = .shy
        case .bridge where !trust.opened:
            if let number = trust.number, p.distance(to: number.position) < 32 { trust.drag = .number }
        case .erase where !trust.opened:
            if let spot = trust.gates.first?.position, spot.distance(to: p) < cell {
                trust.drag = .rub
            }
        case .rewind where !trust.opened && moves >= 3:
            trust.drag = .clock
            trust.turn = 0
            trust.lastAngle = nil
            trackCircle(p)
        case .eclipse where !trust.opened:
            if trust.companion != nil, let fixed = trust.fixed {
                if p.distance(to: fixed.position) < near { swap(&trust.companion, &trust.fixed) }
                if let ball = trust.companion, p.distance(to: ball.position) < near {
                    trust.original = ball.position
                    trust.drag = .merge
                    ball.zPosition = 26
                }
            }
        case .sticker where p.distance(to: holeNode.position) < near:
            trust.drag = .peel
            trust.original = holeNode.position
            holeNode.removeAllActions()
            holeNode.setScale(1.16)
            holeNode.zPosition = 26
        case .loading where !trust.opened && onBall:
            marble.removeAction(forKey: "load")
            marble.position = self.point(level.start)
            openTrust()
        default: break
        }
        if trust.capturing { Haptics.tap(.light) }
        return trust.capturing
    }

    func trustMoved(_ point: CGPoint, touches: Set<UITouch>) {
        if trust.drag == .pair {
            guard let first = trust.firstFinger, let second = touches.first(where: { $0 != first }) else { return }
            movePair(first.location(in: boardLayer), second.location(in: boardLayer))
        } else {
            dragTrust(boardLayer.convert(point, from: self))
        }
    }

    func dragTrust(_ p: CGPoint) {
        defer { trust.last = p }
        switch trust.drag {
        case .stage: guideMarble(to: p)
        case .number: trust.number?.position = p
        case .rub:
            guard let gate = trust.gates.first, !trust.opened, gate.position.distance(to: p) < cell else { return }
            trust.travel += min(cell*0.48, p.distance(to: trust.last))
            let fraction = min(1, trust.travel/(cell*4))
            gate.alpha = 1 - fraction * 0.82
            if fraction >= 1 {
                gate.removeFromParent()
                openTrust()
            }
        case .clock: trackCircle(p)
        case .merge: trust.companion?.position = p
        case .peel: holeNode.position = p
        case .finish: marble.position = p
        default: break
        }
    }

    func trustEnded(_ point: CGPoint, cancelled: Bool = false) {
        let p = boardLayer.convert(point, from: self)
        let range = max(31, cell * 0.82)
        defer {
            trust.drag = nil
            trust.firstFinger = nil
            twistTouchEnded()
        }
        switch trust.drag {
        case .stage: marbleView?.mood = .awake
        case .number:
            if !cancelled, let tile = trust.gates.first, tile.position.distance(to: p) < range {
                trust.number?.position = tile.position
                trust.number?.textColor = Palette.text
                trust.number?.zPosition = 8
                (tile as? SKShapeNode)?.fillColor = Palette.star
                openTrust()
            } else { trust.number?.position = trust.original }
        case .clock:
            if !cancelled, trust.turn > .pi * 1.55 { rewindThree() }
            else { squish() }
        case .merge:
            if !cancelled, let target = trust.fixed, target.position.distance(to: p) < range {
                target.isHidden = true
                trust.companion?.isHidden = true
                holeNode.isHidden = false
                holeNode.position = target.position
                holeNode.run(.move(to: self.point(level.hole), duration: 0.28))
                trust.expiry = elapsed + 8
                let bar = SKShapeNode(rectOf: CGSize(width: cell, height: 3), cornerRadius: 1.5)
                bar.position = CGPoint(x: 0, y: -cell * 0.49)
                bar.strokeColor = .clear
                bar.fillColor = Palette.star
                holeNode.addChild(bar)
                trust.timer = bar
                openTrust()
            } else {
                trust.companion?.position = trust.original
                trust.companion?.zPosition = 17
            }
        case .peel:
            holeNode.setScale(1)
            holeNode.zPosition = 3
            if !cancelled, p.distance(to: marble.position) < range {
                holeNode.position = marble.position
                trust.finishPoint = marble.position
                dropIntoHole()
            } else { holeNode.position = trust.original }
        case .finish:
            if !cancelled, let goal = trust.finishPoint, goal.distance(to: p) < max(24, cell*0.67) {
                marble.position = goal
                dropIntoHole()
            } else { marble.position = trust.original }
        default: break
        }
    }

    /// Sweep in short steps so fast drags cannot tunnel through a wall or cut a diagonal corner.
    private func guideMarble(to destination: CGPoint) {
        let start = marble.position
        let delta = CGVector(dx: destination.x - start.x, dy: destination.y - start.y)
        let steps = max(1, Int(ceil(hypot(delta.dx,delta.dy) / (cell * 0.08))))
        for i in 1...steps {
            let t = CGFloat(i)/CGFloat(steps)
            let p = CGPoint(x: start.x + delta.dx*t, y: start.y + delta.dy*t)
            guard gridRect.insetBy(dx: marbleRadius, dy: marbleRadius).contains(p),
                  !level.solid.contains(where: { blockRect($0).insetBy(dx: -marbleRadius, dy: -marbleRadius).contains(p) }) else {
                if destination.distance(to: marble.position) > marbleRadius + 10 {
                    trust.drag = nil
                    marbleView?.mood = .awake
                    Haptics.tap(.soft)
                }
                return
            }
            marble.position = p
            if p.distance(to: holeNode.position) < cell*0.38 { dropIntoHole(); return }
        }
    }

    private func trackCircle(_ point: CGPoint) {
        let dx = point.x - gridRect.midX, dy = point.y - gridRect.midY
        guard hypot(dx,dy) > cell*0.55 else { trust.lastAngle = nil; return }
        let angle = atan2(dy,dx)
        if let last = trust.lastAngle {
            let step = atan2(sin(angle-last),cos(angle-last))
            if abs(step) < .pi/2 { trust.turn += step }
        }
        trust.lastAngle = angle
    }

    private func rewindThree() {
        guard trust.history.count == 4 else { return }
        openTrust()
        state = .moving
        let stops = trust.history.dropLast().reversed().map { SKAction.move(to: point($0), duration: 0.22) }
        Sound.shared.play(.whoosh)
        marble.run(.sequence(stops)) { [weak self] in
            guard let self else { return }
            self.play = self.level.initialState
            self.state = .ready
        }
    }

    func beginPair(_ a: CGPoint, _ b: CGPoint) -> Bool {
        let target = level.trick == .lock ? holeNode.position : marble.position
        let midpoint = CGPoint(x: (a.x+b.x)/2, y: (a.y+b.y)/2)
        // Edge starts can place one finger on the marble and one further inside.
        guard midpoint.distance(to: target) < cell*1.5 || min(a.distance(to: target), b.distance(to: target)) < cell else { return false }
        trust.spread = a.distance(to: b)
        guard trust.spread > 38 else { return false }
        trust.drag = .pair
        trust.turn = 0
        trust.lastAngle = atan2(b.y-a.y, b.x-a.x)
        Haptics.tap(.light)
        return true
    }

    func movePair(_ a: CGPoint, _ b: CGPoint) {
        guard !trust.opened else { return }
        if level.trick == .shrink {
            if a.distance(to: b) < trust.spread * 0.62 {
                openTrust()
                marble.run(.scale(to: 0.36, duration: 0.15))
            }
            return
        }
        let angle = atan2(b.y-a.y, b.x-a.x)
        if let last = trust.lastAngle {
            let step = atan2(sin(angle-last),cos(angle-last))
            let sign: CGFloat = trust.clicks == 1 ? 1 : -1
            trust.turn = max(0, trust.turn + sign * step)
            holeNode.zRotation = sign * trust.turn
            if trust.turn > .pi/3 {
                trust.clicks += 1
                trust.turn = 0
                Haptics.tap(.rigid)
                Sound.shared.play(.knock)
                let pip = SKShapeNode(circleOfRadius: 3)
                pip.fillColor = Palette.star
                pip.strokeColor = .clear
                pip.position = CGPoint(x: CGFloat(trust.clicks-2)*10, y: cell*0.49)
                holeNode.addChild(pip)
                holeNode.zRotation = 0
                if trust.clicks == 3 { openTrust() }
            }
        }
        trust.lastAngle = angle
    }
}

extension BoardScene {
    func trustExample(_ trick: Trick, on node: SKNode, color: UIColor) -> Bool {
        func hand(_ p: CGPoint, _ action: SKAction) {
            let finger = symbolSprite("hand.point.up.fill", size: 31, color: color)
            finger.position = boardLayer.convert(p, to: self)
            finger.position.y -= 15
            node.addChild(finger)
            finger.run(.sequence([action, .fadeOut(withDuration: 0.25)]))
        }
        func drag(_ p: CGPoint, _ q: CGPoint) {
            hand(p, .moveBy(x: q.x-p.x, y: q.y-p.y, duration: 1.3))
        }
        let ball = marble.position
        if trust.carrying, let end = trust.finishPoint { drag(ball,end); return true }
        if trust.opened { return false }
        let pulse = SKAction.repeat(.sequence([.scale(to: 0.7, duration: 0.16), .scale(to: 1, duration: 0.16)]), count: 2)
        switch trick {
        case .stage: hand(ball, .wait(forDuration: 1.6))
        case .quake, .gravity:
            let icon = symbolSprite("iphone", size: 52, color: color)
            icon.position = CGPoint(x: size.width/2, y: size.height/2)
            node.addChild(icon)
            let duration = trick == .gravity ? 0.5 : 0.09
            icon.run(.repeat(.sequence([.rotate(toAngle: 0.5, duration: duration),
                                        .rotate(toAngle: -0.5, duration: duration),
                                        .rotate(toAngle: 0, duration: duration)]), count: trick == .gravity ? 1 : 5))
        case .bridge: drag(trust.original, point(level.gates[0]))
        case .erase:
            hand(point(level.gates[0]), .repeat(.sequence([.moveBy(x: 20, y: 0, duration: 0.14),
                                                          .moveBy(x: -20, y: 0, duration: 0.14)]), count: 5))
        case .flatten, .loading: hand(ball,pulse)
        case .rewind where moves >= 3:
            let circle = CGMutablePath()
            circle.addArc(center: CGPoint(x: gridRect.midX, y: gridRect.midY), radius: cell*1.6,
                          startAngle: 0, endAngle: .pi*2, clockwise: false)
            hand(.zero, .follow(circle, asOffset: false, orientToPath: false, duration: 1.7))
        case .lock:
            for sign: CGFloat in [-1,1] {
                let p = holeNode.position
                let path = CGMutablePath()
                let angle: CGFloat = sign == 1 ? 0 : .pi
                path.addArc(center: p, radius: cell, startAngle: angle, endAngle: angle - 1.35, clockwise: true)
                let turn = SKAction.follow(path, asOffset: false, orientToPath: false, duration: 0.63)
                hand(p, .sequence([turn,turn.reversed(),turn]))
            }
        case .restart:
            if let restartButton { hand(restartButton.position,pulse) }
        case .eclipse:
            if let a = trust.companion, let b = trust.fixed { drag(a.position,b.position) }
        case .sticker: drag(holeNode.position,ball)
        case .shrink:
            for sign: CGFloat in [-1,1] { drag(CGPoint(x: ball.x + sign*cell, y: ball.y),ball) }
        default: return false
        }
        return true
    }
}
