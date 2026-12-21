import SpriteKit

/// Base class for every level. It shows the "law" card, runs the Lawyer's hints,
/// and turns `fail` / `solve` calls into feedback and a sentence.
///
/// Subclasses override `lawText`, `hints`, and the `build…` / `level…` hooks.
class LevelScene: SKScene {
    var lawNumber = 1

    // MARK: Override in levels

    var lawText: String { "" }
    var hints: [String] { [] }
    var sceneColor: UIColor { Theme.paper }

    func buildLevel() {}
    func levelDidBegin() {}
    func levelUpdate(_ dt: TimeInterval) {}
    func levelTouchBegan(_ point: CGPoint, touch: UITouch) {}
    func levelTouchMoved(_ point: CGPoint, touch: UITouch) {}
    func levelTouchEnded(_ point: CGPoint, touch: UITouch) {}
    func levelWillExit() {}

    // MARK: State

    let world = SKNode()
    let hud = SKNode()

    private(set) var isPlaying = false
    private(set) var isSolved = false
    private(set) var elapsed: TimeInterval = 0
    private(set) var fails = 0
    private(set) var hintsShown = 0
    private var hintsRequested = 0
    private var lastUpdate: TimeInterval?
    private var nextAutoHintAt: TimeInterval = 20
    private var lawCard: SKNode?
    private var lawyerButton: SKNode?
    private var hintBubble: SKNode?

    /// Safe area with sensible minimums, so nothing hides under the Dynamic Island or home bar.
    var safe: UIEdgeInsets {
        let insets = GameDirector.shared.safeInsets
        return UIEdgeInsets(top: max(insets.top, 40), left: insets.left, bottom: max(insets.bottom, 16), right: insets.right)
    }
    var playTop: CGFloat { size.height - safe.top }
    var playBottom: CGFloat { safe.bottom }
    var center: CGPoint { CGPoint(x: size.width / 2, y: size.height / 2) }

    // MARK: Lifecycle

    override func didMove(to view: SKView) {
        backgroundColor = sceneColor
        anchorPoint = .zero
        hud.zPosition = 1000
        addChild(world)
        addChild(hud)
        buildLevel()
        buildLawyerButton()
        showLawCard()
    }

    override func willMove(from view: SKView) {
        levelWillExit()
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = min(currentTime - (lastUpdate ?? currentTime), 1.0 / 20.0)
        lastUpdate = currentTime
        guard isPlaying else { return }
        elapsed += dt
        if elapsed >= nextAutoHintAt, hintsShown < hints.count {
            showHint()
            nextAutoHintAt = elapsed + 20
        }
        levelUpdate(dt)
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if lawCard != nil {
            dismissLawCard()
            return
        }
        for touch in touches {
            let point = touch.location(in: self)
            if let button = lawyerButton,
               button.calculateAccumulatedFrame().insetBy(dx: -12, dy: -12).contains(point) {
                requestHint()
                continue
            }
            if isPlaying { levelTouchBegan(point, touch: touch) }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isPlaying else { return }
        for touch in touches { levelTouchMoved(touch.location(in: self), touch: touch) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { levelTouchEnded(touch.location(in: self), touch: touch) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchesEnded(touches, with: event)
    }

    // MARK: Law card

    private func showLawCard() {
        let card = SKNode()
        card.zPosition = 2000
        let dim = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.55), size: size)
        dim.anchorPoint = .zero
        card.addChild(dim)

        let width = min(size.width - 48, 340)
        let panel = makeBox(CGSize(width: width, height: 260), radius: 18, fill: Theme.paper, line: 4)
        panel.position = center
        card.addChild(panel)

        let header = makeLabel("LAW #\(lawNumber)", size: 22, color: Theme.red)
        header.position = CGPoint(x: 0, y: 88)
        panel.addChild(header)
        let body = makeLabel(lawText, size: 30, width: width - 44)
        body.position = CGPoint(x: 0, y: 8)
        panel.addChild(body)
        let footer = makeLabel("laws are made to be broken", size: 14, color: Theme.fadedInk, font: Theme.medium)
        footer.position = CGPoint(x: 0, y: -96)
        panel.addChild(footer)

        panel.setScale(0.6)
        panel.alpha = 0
        let appear = SKAction.group([.fadeIn(withDuration: 0.2), .scale(to: 1, duration: 0.25)])
        appear.timingMode = .easeOut
        panel.run(appear)

        addChild(card)
        lawCard = card
        run(.sequence([.wait(forDuration: 3.0), .run { [weak self] in self?.dismissLawCard() }]), withKey: "lawCard")
    }

    private func dismissLawCard() {
        guard let card = lawCard else { return }
        lawCard = nil
        removeAction(forKey: "lawCard")
        card.run(.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()]))
        isPlaying = true
        levelDidBegin()
    }

    // MARK: Lawyer hints

    private func buildLawyerButton() {
        let button = SKNode()
        let badge = makeCircle(24, fill: Theme.mustard, line: 3)
        button.addChild(badge)
        let mark = makeLabel("?", size: 26, color: Theme.ink)
        button.addChild(mark)
        let caption = makeLabel("lawyer", size: 11, color: Theme.ink, font: Theme.bold)
        caption.position = CGPoint(x: 0, y: -36)
        let plate = makeBox(CGSize(width: 54, height: 16), radius: 5, fill: Theme.paper, line: 1.5)
        plate.position = caption.position
        button.addChild(plate)
        button.addChild(caption)
        button.position = CGPoint(x: safe.left + 40, y: playBottom + 48)
        hud.addChild(button)
        lawyerButton = button
    }

    /// Asking the Lawyer early costs two extra years.
    private func requestHint() {
        guard isPlaying, !hints.isEmpty else { return }
        if hintsShown < hints.count { hintsRequested += 1 }
        showHint()
    }

    private func showHint() {
        guard !hints.isEmpty else { return }
        let text = hints[min(hintsShown, hints.count - 1)]
        hintsShown = min(hintsShown + 1, hints.count)
        hintBubble?.removeFromParent()

        let bubble = SKNode()
        let width = size.width - safe.left - safe.right - 110
        let label = makeLabel(text, size: 17, color: Theme.ink, font: Theme.medium, width: width - 28)
        let height = max(label.frame.height + 26, 54)
        let box = makeBox(CGSize(width: width, height: height), radius: 14, fill: .white, line: 3)
        bubble.addChild(box)
        bubble.addChild(label)
        bubble.position = CGPoint(x: safe.left + 78 + width / 2, y: playBottom + 48 + height / 2 - 20)
        bubble.alpha = 0
        bubble.run(.sequence([.fadeIn(withDuration: 0.15), .wait(forDuration: 7), .fadeOut(withDuration: 0.4), .removeFromParent()]))
        hud.addChild(bubble)
        hintBubble = bubble
        lawyerButton?.run(.sequence([.scale(to: 1.2, duration: 0.1), .scale(to: 1, duration: 0.15)]))
        Haptics.tap(.soft)
    }

    // MARK: Feedback

    /// A counted mistake with a loud red flash.
    func fail(_ message: String = "BUSTED!") {
        fails += 1
        Haptics.error()
        let flash = SKSpriteNode(color: Theme.red.withAlphaComponent(0.4), size: size)
        flash.anchorPoint = .zero
        flash.zPosition = 900
        addChild(flash)
        flash.run(.sequence([.fadeOut(withDuration: 0.45), .removeFromParent()]))
        stamp(message, color: Theme.red)
        world.run(.sequence([
            .moveBy(x: 12, y: 0, duration: 0.04), .moveBy(x: -24, y: 0, duration: 0.06),
            .moveBy(x: 18, y: 0, duration: 0.05), .moveBy(x: -6, y: 0, duration: 0.04),
        ]))
    }

    /// A counted mistake that the level reacts to in its own, quieter way.
    func noteFail() {
        fails += 1
    }

    /// A short line of text that floats up from a point and fades.
    func quip(_ text: String, at point: CGPoint, color: UIColor = Theme.ink, size fontSize: CGFloat = 22) {
        let label = makeLabel(text, size: fontSize, color: color, font: Theme.heavy)
        let x = min(max(point.x, 90), size.width - 90)
        label.position = CGPoint(x: x, y: point.y + 40)
        label.zPosition = 800
        addChild(label)
        label.run(.sequence([
            .group([.moveBy(x: 0, y: 46, duration: 0.9), .sequence([.wait(forDuration: 0.5), .fadeOut(withDuration: 0.4)])]),
            .removeFromParent(),
        ]))
    }

    func stamp(_ text: String, color: UIColor, hold: TimeInterval = 0.6) {
        let node = SKNode()
        let label = makeLabel(text, size: 48, color: color)
        let border = makeBox(CGSize(width: label.frame.width + 36, height: 76), radius: 10, fill: .clear, stroke: color, line: 6)
        node.addChild(border)
        node.addChild(label)
        node.position = center
        node.zPosition = 950
        node.zRotation = -0.12
        node.setScale(2.2)
        node.alpha = 0
        addChild(node)
        let slam = SKAction.group([.fadeIn(withDuration: 0.08), .scale(to: 1, duration: 0.12)])
        node.run(.sequence([slam, .wait(forDuration: hold), .fadeOut(withDuration: 0.3), .removeFromParent()]))
    }

    /// Ends the level: stamp, haptic, then the Sentence screen.
    func solve(stamp text: String = "LAW BROKEN") {
        guard !isSolved else { return }
        isSolved = true
        isPlaying = false
        Haptics.success()
        hintBubble?.removeFromParent()
        stamp(text, color: Theme.green, hold: 1.1)
        run(.sequence([.wait(forDuration: 1.7), .run { [weak self] in self?.finish() }]))
    }

    private func finish() {
        let result = CaseResult(
            levelID: String(describing: type(of: self)),
            lawNumber: lawNumber,
            lawText: lawText,
            elapsed: elapsed,
            fails: fails,
            hintsRequested: hintsRequested
        )
        GameDirector.shared.showSentence(result)
    }
}
