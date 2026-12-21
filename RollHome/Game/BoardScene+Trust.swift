import SpriteKit

/// Temporary objects belong to the scene, so leaving a puzzle cancels every gesture and timer.
final class TrustPlay {
    enum Drag { case stage, number, rub, clock, pair, merge, peel, finish }
    var drag: Drag?
    var capturing: Bool { drag != nil }
    var opened = false
    var carrying = false
    var finishPoint: CGPoint?
    var titleO = CGPoint.zero
    var original = CGPoint.zero
    var last = CGPoint.zero
    var travel: CGFloat = 0
    var lastTap = -1.0
    var firstFinger: UITouch?
    var spread: CGFloat = 0
    var turn: CGFloat = 0
    var clicks = 0
    var lastAngle: CGFloat?
    var expiry = 0.0
    var neutral = true
    var history: [Cell] = []
    var gates: [SKNode] = []
    var companion: MarbleNode?
    var fixed: MarbleNode?
    var prop: SKNode?
    var timer: SKShapeNode?
    var number: TextNode?
    var wallDestination: CGPoint?
}

extension BoardScene {
    var trustExtraFinish: Bool { level.trick == .victory || level.trick == .title }

    func startTrust(_ trick: Trick) {
        let input = InputHub.shared
        trust.history = [level.start]
        switch trick {
        case .missing, .escape, .stage: break
        case .quake:
            input.startMotion(for: self)
            // The displaced block slides back into its row when the tray shakes.
            if let block = level.blocks.sorted(by: { $0.r == $1.r ? $0.c < $1.c : $0.r < $1.r }).first,
               let node = blockNodes[block] {
                trust.wallDestination = point(block)
                node.isHidden = true
            }
        case .bridge:
            if let text = childNode(withName: "levelTitle") as? TextNode {
                text.string = "Level"
                text.position.x -= 17
                let number = TextNode("51", size: 22, weight: .heavy, color: Palette.star)
                number.position = CGPoint(x: text.position.x + 49, y: text.position.y)
                number.zPosition = 80
                addChild(number)
                trust.number = number
                trust.original = number.position
            }
        case .deja:
            // Retrace the actual winning path, including detours and intermediate stops.
            trust.history = level.bridgeTrace()
            marble.position = point(level.hole)
            holeNode.position = point(level.start)
            trust.finishPoint = point(level.start)
        case .gravity:
            trust.neutral = false
            input.startMotion(for: self)
            centerMaze()
        case .jealous:
            if let trap = level.trap, let partner = level.partner {
                let pit = SKShapeNode(circleOfRadius: cell * 0.4)
                pit.fillColor = UIColor(hex: 0x160F24)
                pit.strokeColor = Palette.marble
                pit.lineWidth = 2
                pit.position = point(trap)
                pit.zPosition = 4
                pit.addChild(symbolSprite("bolt.fill", size: cell * 0.32, color: Palette.marble))
                boardLayer.addChild(pit)
                trust.companion = extraMarble(at: partner, skin: .beach)
                seal()
            }
        case .rewind:
            holeNode.position = point(level.holes[1])
            seal()
        case .lock: seal()
        case .eclipse:
            holeNode.isHidden = true
            trust.fixed = extraMarble(at: level.hole, skin: .gold)
            if let partner = level.partner { trust.companion = extraMarble(at: partner, skin: .moon) }
        case .sticker:
            let tab = symbolSprite("triangle.fill", size: cell * 0.25, color: .white)
            tab.position = CGPoint(x: cell*0.3, y: -cell*0.29)
            tab.zRotation = -.pi/4
            holeNode.addChild(tab)
        case .loading: fakeLoading()
        case .tutorial:
            run(.sequence([.wait(forDuration: 0.65), .run { [weak self] in
                guard let self, self.moves == 0,
                      let right = self.level.hint(from: self.play, moves: 0, pending: nil)?.direction else { return }
                self.demonstrate(.swipe(right.opposite))
            }]), withKey: "falseLesson")
        case .title:
            trust.titleO = HomeScene.finaleTitle(in: self, top: size.height - safe.top - 43)
            let button = makeButton("Play  ·  Level 65", width: 242)
            button.name = "titlePlay"
            button.position = CGPoint(x: size.width/2, y: safe.bottom + 97)
            addChild(button)
            let label = TextNode("Levels", size: 17, weight: .bold)
            label.name = "titleLevels"
            label.position = CGPoint(x: size.width/2, y: safe.bottom + 50)
            addChild(label)
        case .victory, .erase, .flatten, .restart, .shrink: break
        }
        buildGates(trick)
    }

    private func extraMarble(at spot: Cell, skin: MarbleSkin) -> MarbleNode {
        let ball = MarbleNode(radius: marbleRadius, skin: skin)
        ball.position = point(spot)
        ball.zPosition = 17
        boardLayer.addChild(ball)
        return ball
    }

    private func seal() {
        let seal = symbolSprite("lock.fill", size: cell*0.36, color: Palette.star)
        seal.zPosition = 4
        holeNode.addChild(seal)
        trust.prop = seal
    }

    private func buildGates(_ trick: Trick) {
        let removed = trick == .restart ? UserDefaults.standard.integer(forKey: "trust.removed") : 0
        for (i, spot) in level.gates.enumerated() {
            if trick == .restart, i < removed { continue }
            let size = CGSize(width: cell * 0.94, height: cell * 0.94)
            let wall = SKShapeNode(rectOf: size, cornerRadius: cell * 0.17)
            wall.position = point(spot)
            wall.zPosition = 6
            wall.fillColor = Palette.block
            wall.strokeColor = Palette.blockEdge
            wall.lineWidth = 2
            switch trick {
            case .bridge, .deja:
                wall.fillColor = chapter.backBottom
                wall.strokeColor = chapter.holeRim
                if trick == .deja {
                    wall.fillColor = Palette.star
                    wall.addChild(TextNode("51", size: 17, weight: .heavy))
                }
            case .flatten, .shrink:
                wall.zPosition = 24
                let gap = SKShapeNode(rectOf: CGSize(width: cell*0.83, height: cell*0.25), cornerRadius: cell*0.08)
                gap.fillColor = chapter.backBottom
                gap.strokeColor = .clear
                gap.position.y = trick == .flatten ? -cell*0.18 : 0
                wall.addChild(gap)
            case .erase:
                wall.addChild(symbolSprite("scribble", size: cell*0.47, color: Palette.blockEdge))
            case .restart:
                wall.addChild(symbolSprite("arrow.counterclockwise", size: cell*0.36, color: Palette.blockEdge))
            default: break
            }
            boardLayer.addChild(wall)
            trust.gates.append(wall)
        }
        if trick == .restart { trust.opened = trust.gates.isEmpty }
    }

    private func fakeLoading() {
        let veil = SKShapeNode(rect: boardFrame, cornerRadius: 23)
        veil.fillColor = chapter.backBottom
        veil.strokeColor = .clear
        veil.zPosition = 15
        boardLayer.addChild(veil)
        let label = TextNode("Loading…", size: 24, weight: .heavy, color: titleInk)
        label.position = CGPoint(x: gridRect.midX, y: gridRect.midY + 54)
        veil.addChild(label)
        let track = SKShapeNode(rectOf: CGSize(width: cell*4.8, height: 10), cornerRadius: 5)
        track.fillColor = chapter.blockEdge
        track.strokeColor = .clear
        track.position = CGPoint(x: gridRect.midX, y: gridRect.midY)
        veil.addChild(track)
        marble.position = track.position
        if !UIAccessibility.isReduceMotionEnabled {
            marble.run(.repeatForever(.sequence([.moveBy(x: cell*1.9, y: 0, duration: 0.65),
                                                  .moveBy(x: -cell*3.8, y: 0, duration: 1.3),
                                                  .moveBy(x: cell*1.9, y: 0, duration: 0.65)])), withKey: "load")
        }
        trust.prop = veil
    }

    func centerMaze() {
        boardLayer.position = CGPoint(x: size.width/2 - marble.position.x, y: gridRect.midY - marble.position.y)
    }

    func updateTrust(_ trick: Trick) {
        guard finishedAt == nil else { return }
        let input = InputHub.shared
        if trick == .jealous, let other = trust.companion { other.rollWith(other) }
        if trick == .loading, !trust.opened { marbleView?.rollWith(marble) }
        if trick == .eclipse, trust.opened {
            let remaining = max(0, trust.expiry - elapsed)
            trust.timer?.xScale = remaining / 8
            if remaining == 0, state == .ready {
                trust.opened = false
                trust.timer?.removeFromParent()
                trust.fixed?.isHidden = false
                trust.companion?.isHidden = false
                if let spot = level.partner { trust.companion?.position = point(spot) }
                trust.fixed?.position = point(level.hole)
                holeNode.position = point(level.hole)
                holeNode.isHidden = true
                Haptics.tap(.soft)
            }
        }
        guard state == .ready else { return }
        if trick == .quake, !trust.opened, input.isShaking {
            openTrust()
            input.stopMotion(for: self)
            let wall = trust.gates.first
            wall?.run(.sequence([.move(to: trust.wallDestination ?? point(level.hole), duration: 0.32), .removeFromParent()]))
            run(.wait(forDuration: 0.32)) { [weak self] in self?.blockNodes.values.forEach { $0.isHidden = false } }
            if !UIAccessibility.isReduceMotionEnabled {
                boardLayer.run(.repeat(.sequence([.moveBy(x: 5, y: 0, duration: 0.04),
                                                   .moveBy(x: -5, y: 0, duration: 0.04)]), count: 3))
            }
        }
        if trick == .gravity {
            let g = input.gravity
            if max(abs(g.dx), abs(g.dy)) < 0.24 { trust.neutral = true }
            guard trust.neutral, elapsed > 1, max(abs(g.dx), abs(g.dy)) > 0.47 else { return }
            trust.neutral = false
            // The tray follows the tilt. The fixed marble travels the opposite way on the grid.
            let direction: Direction = abs(g.dx) > abs(g.dy) ? (g.dx > 0 ? .left : .right) : (g.dy > 0 ? .down : .up)
            slide(direction)
        }
    }

    func openTrust() {
        trust.opened = true
        clearHintArtwork()
        trust.prop?.removeFromParent()
        signal(at: marble.position)
        Sound.shared.play(.pop)
        Haptics.tap(.rigid)
    }

    func trustRestart() -> Bool {
        guard level.trick == .restart, !trust.gates.isEmpty else { return false }
        let wall = trust.gates.removeFirst()
        UserDefaults.standard.set(level.gates.count - trust.gates.count, forKey: "trust.removed")
        wall.run(.sequence([.scale(to: 0.05, duration: 0.2), .removeFromParent()]))
        signal(at: wall.position)
        Haptics.tap(.medium)
        if trust.gates.isEmpty { openTrust() }
        return true
    }

    /// The ordinary slide engine still owns walls, collisions, scoring and motion.
    func trustHandlesSwipe(_ trick: Trick, _ direction: Direction) -> Bool {
        if trust.carrying { squish(); return true }
        switch trick {
        case .stage, .sticker, .gravity: squish(); return true
        case .deja:
            guard trust.history.count > 1, let from = trust.history.last else { return true }
            let to = trust.history[trust.history.count-2]
            guard from.heading(to: to) == direction else { squish(); return true }
            trust.history.removeLast()
            moves += 1
            state = .moving
            let done = trust.history.count == 1
            if done { finishedAt = elapsed }
            Sound.shared.play(.roll)
            let roll = SKAction.move(to: point(to), duration: 0.08 + Double(abs(from.c-to.c) + abs(from.r-to.r))*0.04)
            roll.timingMode = .easeInEaseOut
            marble.run(roll) { [weak self] in
                if done { self?.dropIntoHole() } else { self?.state = .ready }
            }
            return true
        case .quake, .bridge, .erase, .restart, .lock, .eclipse, .shrink, .loading:
            if !trust.opened { squish(); return true }
        case .flatten:
            if !trust.opened, let roll = level.move(play, direction), roll.route.contains(where: level.gates.contains) {
                squish()
                signal(at: point(level.gates[0]))
                return true
            }
        case .rewind:
            if !trust.opened, moves >= 3 { squish(); return true }
        default: break
        }
        return false
    }

    func trustWillRoll(_ trick: Trick, before: PlayState, result: MoveResult) {
        switch trick {
        case .bridge, .rewind:
            trust.history.append(result.state.marble)
            if trick == .bridge, result.rolledIn {
                UserDefaults.standard.set(trust.history.map { $0.r * level.cols + $0.c }, forKey: "trust.bridge")
            }
        case .jealous:
            guard before.copycat != nil, let other = trust.companion, let to = result.state.copycat ?? level.trap else { return }
            let roll = SKAction.move(to: point(to), duration: 0.045 + Double(result.route.count)*0.036)
            roll.timingMode = .easeInEaseOut
            if result.state.copycat == nil {
                other.run(.sequence([roll, .scale(to: 0, duration: 0.16), .removeFromParent()]))
                openTrust()
            } else { other.run(roll) }
        default: break
        }
    }

    func trustDidRoll(_ trick: Trick) {
        if trick == .flatten, trust.opened {
            trust.opened = false
            marble.run(.scale(to: 1, duration: 0.12), withKey: "flat")
        }
        if trick == .rewind, !trust.opened {
            let next = moves == 3 ? 0 : moves+1
            holeNode.run(.move(to: point(level.holes[next]), duration: 0.16))
            if moves == 3 { signal(at: point(level.hole)) }
        }
    }

    /// Only the fake card appears here. No star or unlock is recorded until the real drop.
    func presentFalseFinish() {
        state = .ready
        clearHintArtwork()
        trust.carrying = true
        if level.trick == .title {
            trust.finishPoint = trust.titleO
            holeNode.isHidden = true
            marbleView?.mood = .surprised
        } else {
            let panel = SKShapeNode(rectOf: CGSize(width: min(300, size.width - 42), height: 294), cornerRadius: 30)
            panel.position = CGPoint(x: gridRect.midX, y: gridRect.midY)
            panel.fillColor = .white
            panel.strokeColor = .clear
            panel.zPosition = 32
            boardLayer.addChild(panel)
            let heading = TextNode("Perfect!", size: 31, weight: .heavy)
            heading.position.y = 105
            panel.addChild(heading)
            for i in -1...1 {
                let star = starNode(radius: 22, filled: true)
                star.position = CGPoint(x: CGFloat(i)*52, y: 53)
                panel.addChild(star)
            }
            let next = makeButton("Continue", width: 220)
            next.position = CGPoint(x: 0, y: -92)
            next.children.last?.position.x = -20
            panel.addChild(next)
            let goal = CGPoint(x: gridRect.midX + 72, y: gridRect.midY - 92)
            trust.finishPoint = goal
            holeNode.position = goal
            holeNode.zPosition = 33
            holeNode.setScale(min(1, 20 / marbleRadius))
            marble.position = CGPoint(x: gridRect.midX - 62, y: gridRect.midY-12)
            marble.zPosition = 36
            Sound.shared.play(.star)
        }
        trust.original = marble.position
    }
}
