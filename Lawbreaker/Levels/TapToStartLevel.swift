import SpriteKit

/// LAW #1: the title screen's START button runs from any finger that comes at it.
/// The way to break the law: hold a thumb still and tilt the phone so the button slides under it.
final class TapToStartLevel: LevelScene {
    override var lawText: String { "Thou shalt tap to start." }
    override var hints: [String] {
        [
            "Buttons hate being chased. Let it come to you.",
            "Hold one thumb still on the screen, then tilt the phone so the button slides under it.",
        ]
    }

    private struct HeldTouch {
        var point: CGPoint
        var since: TimeInterval
    }

    private let button = SKNode()
    private let buttonLabel = makeLabel("TAP TO START", size: 26, color: .white)
    private let buttonSize = CGSize(width: 230, height: 72)
    private var velocity = CGVector.zero
    private var held: [ObjectIdentifier: HeldTouch] = [:]
    private let quips = ["Nope.", "Too slow!", "Rude.", "Nice try.", "Hands off!", "Ew, fingers.", "Not today."]
    private var quipIndex = 0

    private let tiltForce: CGFloat = 1500
    private let dodgeSpeed: CGFloat = 1800

    override func buildLevel() {
        for x in stride(from: CGFloat(24), to: size.width, by: 46) {
            let bar = SKSpriteNode(color: Theme.ink.withAlphaComponent(0.07), size: CGSize(width: 10, height: size.height))
            bar.anchorPoint = CGPoint(x: 0.5, y: 0)
            bar.position = CGPoint(x: x, y: 0)
            world.addChild(bar)
        }

        let title = makeLabel("LAWBREAKER", size: 46)
        title.position = CGPoint(x: size.width / 2, y: playTop - 70)
        world.addChild(title)
        let subtitle = makeLabel("a game with no respect for the rules", size: 16, color: Theme.fadedInk, font: Theme.medium)
        subtitle.position = CGPoint(x: size.width / 2, y: playTop - 108)
        world.addChild(subtitle)

        let shape = makeBox(buttonSize, radius: 20, fill: Theme.red, line: 4)
        button.addChild(shape)
        button.addChild(buttonLabel)
        button.position = CGPoint(x: size.width / 2, y: size.height * 0.45)
        button.zPosition = 10
        world.addChild(button)
        button.run(.repeatForever(.sequence([.scale(to: 1.05, duration: 0.5), .scale(to: 1, duration: 0.5)])), withKey: "pulse")
    }

    override func levelDidBegin() {
        InputHub.shared.startMotion()
    }

    override func levelWillExit() {
        InputHub.shared.stopMotion()
    }

    override func levelUpdate(_ dt: TimeInterval) {
        let dt = CGFloat(dt)
        let g = InputHub.shared.gravity
        // A tiny tilt shouldn't move it: the button has a little "static friction".
        if hypot(g.dx, g.dy) > 0.06 {
            velocity.dx += g.dx * tiltForce * dt
            velocity.dy += g.dy * tiltForce * dt
        }
        let damping = pow(0.25, dt)
        velocity.dx *= damping
        velocity.dy *= damping

        var p = button.position
        p.x += velocity.dx * dt
        p.y += velocity.dy * dt
        let halfW = buttonSize.width / 2 + 8
        let halfH = buttonSize.height / 2 + 8
        let minX = halfW, maxX = size.width - halfW
        let minY = playBottom + halfH, maxY = playTop - 130 - halfH
        if p.x < minX { p.x = minX; velocity.dx = -velocity.dx * 0.35 }
        if p.x > maxX { p.x = maxX; velocity.dx = -velocity.dx * 0.35 }
        if p.y < minY { p.y = minY; velocity.dy = -velocity.dy * 0.35 }
        if p.y > maxY { p.y = maxY; velocity.dy = -velocity.dy * 0.35 }
        button.position = p

        // The law is broken when the button slides under a finger that was already waiting.
        for touch in held.values where elapsed - touch.since > 0.25 {
            if abs(touch.point.x - p.x) < buttonSize.width / 2, abs(touch.point.y - p.y) < buttonSize.height / 2 {
                pressed()
                return
            }
        }
    }

    override func levelTouchBegan(_ point: CGPoint, touch: UITouch) {
        if point.distance(to: button.position) < 150 {
            dodge(from: point)
        }
        held[ObjectIdentifier(touch)] = HeldTouch(point: point, since: elapsed)
    }

    override func levelTouchMoved(_ point: CGPoint, touch: UITouch) {
        let id = ObjectIdentifier(touch)
        guard var current = held[id] else { return }
        let moved = current.point.distance(to: point) > 4
        current.point = point
        if moved {
            // A finger that is moving is chasing, so it has to start waiting again.
            current.since = elapsed
            if point.distance(to: button.position) < 120 { dodge(from: point) }
        }
        held[id] = current
    }

    override func levelTouchEnded(_ point: CGPoint, touch: UITouch) {
        held[ObjectIdentifier(touch)] = nil
    }

    private func dodge(from point: CGPoint) {
        var dx = button.position.x - point.x
        var dy = button.position.y - point.y
        let length = hypot(dx, dy)
        if length < 5 {
            dx = Bool.random() ? 1 : -1
            dy = 0.3
        } else {
            dx /= length
            dy /= length
        }
        velocity = CGVector(dx: dx * dodgeSpeed, dy: dy * dodgeSpeed)
        noteFail()
        Haptics.tap(.rigid)
        quip(quips[quipIndex % quips.count], at: point)
        quipIndex += 1
        button.run(.sequence([.scaleX(to: 0.85, y: 1.12, duration: 0.06), .scale(to: 1, duration: 0.12)]))
    }

    private func pressed() {
        button.removeAction(forKey: "pulse")
        button.run(.scale(to: 0.9, duration: 0.08))
        buttonLabel.text = "STARTING…"
        solve(stamp: "STARTED!")
    }
}
