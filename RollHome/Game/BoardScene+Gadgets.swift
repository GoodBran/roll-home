import SpriteKit

/// The twists that change the board itself: peel the sticker, fold the board in half,
/// and turn the phone sideways to see the rest of a board that's too wide.
extension BoardScene {
    // MARK: Touch routing

    /// One finger down. On a peel level a touch near the curled corner may start a peel.
    func gestureTouchBegan(_ point: CGPoint) {
        guard level.twist == .peel, !play.peeled, let curl = curlNode else { return }
        let corner = boardLayer.convert(curl.position, to: self)
        if point.distance(to: corner) < cell * 2.2 { peelStart = point }
    }

    /// Two fingers down: the start of a pinch.
    func gestureTouchesBegan(_ touches: Set<UITouch>) {
        guard level.twist == .fold else { return }
        let points = touches.map { $0.location(in: self) }
        guard points.count >= 2 else { return }
        pinchStart = points[0].distance(to: points[1])
        touchUsed = true
    }

    func gestureTouchesMoved(_ touches: Set<UITouch>) {
        if let start = pinchStart {
            let points = touches.filter { $0.phase != .ended && $0.phase != .cancelled }.map { $0.location(in: self) }
            if points.count >= 2, points[0].distance(to: points[1]) < start * 0.7 {
                pinchStart = nil
                tryFold()
            }
            return
        }
        if let start = peelStart, let point = touches.first?.location(in: self) {
            // Dragging the corner up and in toward the middle of the board.
            if start.x - point.x > 30 || point.y - start.y > 30, start.distance(to: point) > 44 {
                peelStart = nil
                touchUsed = true
                peel()
            }
        }
    }

    // MARK: Peel

    /// The bottom-right corner of the board has lifted a little, like an old sticker.
    func buildCurl() {
        let size = cell * 1.15
        let curl = SKNode()
        curl.position = CGPoint(x: boardFrame.maxX, y: boardFrame.minY)
        curl.zPosition = 8
        // The board under the lifted corner, a shade darker.
        let gap = CGMutablePath()
        gap.move(to: .zero)
        gap.addLine(to: CGPoint(x: -size, y: 0))
        gap.addLine(to: CGPoint(x: 0, y: size))
        gap.closeSubpath()
        let under = SKShapeNode(path: gap)
        under.fillColor = Palette.boardSide
        under.strokeColor = .clear
        curl.addChild(under)
        // The back of the sticker, folded over.
        let flap = CGMutablePath()
        flap.move(to: CGPoint(x: -size, y: 0))
        flap.addQuadCurve(to: CGPoint(x: 0, y: size), control: CGPoint(x: -size * 0.92, y: size * 0.92))
        flap.addLine(to: CGPoint(x: -size, y: 0))
        let back = SKShapeNode(path: flap)
        back.fillColor = UIColor(hex: 0xFBF7F0)
        back.strokeColor = Palette.blockEdge.withAlphaComponent(0.35)
        back.lineWidth = 1
        curl.addChild(back)
        boardLayer.addChild(curl)
        curlNode = curl
    }

    /// The sticker comes off: the painted hole goes with it and the real one shows.
    func peel() {
        guard state == .ready, let (next, home) = level.peel(play) else { return }
        play = next
        Badges.unlock(.stickerShock)
        if home {
            finishedAt = elapsed
            state = .moving
        } else {
            scheduleRouteCheck()
        }
        clearHintArtwork()
        Sound.shared.play(.whoosh, volume: 0.8)
        Haptics.tap(.medium)
        if let curl = curlNode {
            curl.removeAllActions()
            let peelAway = SKAction.group([
                .scale(to: 9, duration: 0.55),
                .moveBy(x: -boardFrame.width * 0.3, y: boardFrame.height * 0.3, duration: 0.55),
                .sequence([.wait(forDuration: 0.25), .fadeOut(withDuration: 0.3)]),
            ])
            peelAway.timingMode = .easeIn
            curl.run(.sequence([peelAway, .removeFromParent()]))
        }
        paintedHoleNode?.run(.sequence([
            .wait(forDuration: 0.2), .group([.scale(to: 0.2, duration: 0.25), .fadeOut(withDuration: 0.25)]), .removeFromParent(),
        ]))
        holeNode.isHidden = false
        holeNode.setScale(0)
        holeNode.run(.sequence([.wait(forDuration: 0.35), .scale(to: 1.2, duration: 0.16), .scale(to: 1, duration: 0.1)])) { [weak self] in
            if home { self?.dropIntoHole() }
        }
    }

    // MARK: Fold

    /// Pinched: the half without the marble folds over onto the other half.
    func tryFold() {
        guard state == .ready, level.twist == .fold, play.fold == 0 else { return }
        guard let (next, home) = level.fold(play) else {
            // A block on the flap would land on the marble: the board flexes and refuses.
            let flex = SKAction.sequence([.scaleY(to: 0.96, duration: 0.08), .scaleY(to: 1, duration: 0.15)])
            boardLayer.run(flex)
            squish()
            return
        }
        play = next
        state = .moving
        if home { finishedAt = elapsed }
        Badges.unlock(.origami)
        clearHintArtwork()
        let keepBottom = next.fold == 1
        let mid = gridRect.midY
        let onFlap = { (cell: Cell) in keepBottom ? cell.r < self.level.rows / 2 : cell.r >= self.level.rows / 2 }

        let flap = SKNode()
        flap.position = CGPoint(x: 0, y: mid)
        boardLayer.addChild(flap)
        var carried: [SKNode] = []
        if halfBoards.count == 2 {
            let paper = halfBoards[keepBottom ? 0 : 1]
            paper.zPosition = 0.5
            carried.append(paper)
        }
        for (spot, node) in blockNodes where onFlap(spot) { carried.append(node) }
        for (spot, node) in dotNodes where onFlap(spot) { carried.append(node) }
        for (spot, node) in pillowNodes where onFlap(spot) { carried.append(node) }
        if onFlap(level.hole) { carried.append(holeNode) }
        for node in carried { node.move(toParent: flap) }
        creaseNode?.run(.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()]))

        Sound.shared.play(.whoosh, volume: 0.8)
        Haptics.tap(.medium)
        let over = SKAction.scaleY(to: -1, duration: 0.6)
        over.timingMode = .easeInEaseOut
        // Bring the remaining half back under the thumb as the flap lands.
        let shift = gridRect.height * (keepBottom ? 0.25 : -0.25)
        let center = SKAction.moveTo(y: shift, duration: 0.6)
        center.timingMode = .easeInEaseOut
        boardLayer.run(center)
        flap.run(.sequence([over, .run { Haptics.tap(.rigid); Sound.shared.play(.knock, volume: 0.6) }])) { [weak self] in
            guard let self else { return }
            if home {
                self.dropIntoHole()
            } else {
                self.state = .ready
            }
        }
    }

    // MARK: Sideways

    /// The board turns to fit the screen once the phone has been held sideways for a moment.
    func updateSideways(_ dt: TimeInterval) {
        let gx = InputHub.shared.gravity.dx
        var want = boardAngle
        if gx < -0.6 { want = -.pi / 2 } else if gx > 0.6 { want = .pi / 2 } else if abs(gx) < 0.35 { want = 0 }
        if want != angleVotes.angle { angleVotes = (want, elapsed) }
        guard want != boardAngle, elapsed - angleVotes.since > 0.25 else { return }
        boardAngle = want
        turnBoard(to: want)
    }

    private func turnBoard(to angle: CGFloat) {
        clearHintArtwork()
        let scale: CGFloat
        let position: CGPoint
        if angle == 0 {
            scale = 1
            position = .zero
        } else {
            Badges.unlock(.bigPicture)
            let room = CGSize(width: size.width - 24, height: size.height - safe.top - safe.bottom - 110)
            scale = min(room.height / boardFrame.width, room.width / boardFrame.height)
            let center = CGPoint(x: size.width / 2, y: safe.bottom + 44 + room.height / 2)
            let c = CGPoint(x: boardFrame.midX * scale, y: boardFrame.midY * scale)
            let turned = CGPoint(x: c.x * cos(angle) - c.y * sin(angle), y: c.x * sin(angle) + c.y * cos(angle))
            position = CGPoint(x: center.x - turned.x, y: center.y - turned.y)
        }
        let turn = SKAction.group([
            .rotate(toAngle: angle, duration: 0.45, shortestUnitArc: true),
            .scale(to: scale, duration: 0.45),
            .move(to: position, duration: 0.45),
        ])
        turn.timingMode = .easeInEaseOut
        boardLayer.run(turn, withKey: "turn")
        Sound.shared.play(.whoosh, volume: 0.5)
    }

    // MARK: Shadow

    /// Hitting a shadow makes it darken for a moment: the only tell.
    func flashShadow(_ spot: Cell) {
        guard let shade = shadowNodes[spot] as? SKShapeNode else { return }
        shade.fillColor = UIColor(hex: 0x3B342E, alpha: 0.38)
        shade.run(.sequence([.wait(forDuration: 0.25), .run { [weak shade] in
            shade?.fillColor = UIColor(hex: 0x3B342E, alpha: 0.16)
        }]), withKey: "flash")
    }
}
