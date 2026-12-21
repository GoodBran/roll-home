import SpriteKit

/// The marble: a soft glossy ball with two little eyes. It blinks, looks where it is
/// rolling, sleeps, squeezes its eyes shut when shy and smiles on the way into the hole.
/// Every level has the same marble, so its moods never give a twist away early.
final class MarbleNode: SKNode {
    enum Mood { case awake, asleep, shy, happy, surprised }

    let radius: CGFloat
    /// Squash and stretch apply here, so the shadow stays put on the board.
    private let body = SKNode()
    private let eyes = SKNode()
    private var openEyes: [SKNode] = []
    private var closedEyes: [SKShapeNode] = []
    private var happyEyes: [SKShapeNode] = []

    var mood = Mood.awake {
        didSet { if mood != oldValue { showMood() } }
    }

    /// Drawn as a hole with eyes, for the level where you steer the hole.
    let asHole: Bool

    init(radius: CGFloat, asHole: Bool = false, faceless: Bool = false, skin: MarbleSkin = .current) {
        self.radius = radius
        self.asHole = asHole
        super.init()

        let shadow = SKShapeNode(ellipseOf: CGSize(width: radius * 1.9, height: radius * 0.9))
        shadow.fillColor = UIColor.black.withAlphaComponent(0.13)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: radius * 0.14, y: -radius * 0.72)
        shadow.zPosition = -1
        addChild(shadow)
        addChild(body)

        if asHole {
            shadow.isHidden = true
            let rim = SKShapeNode(circleOfRadius: radius * 1.2)
            rim.fillColor = Palette.holeRim
            rim.strokeColor = .clear
            body.addChild(rim)
            let pit = SKShapeNode(circleOfRadius: radius * 1.03)
            pit.fillColor = Palette.hole
            pit.strokeColor = .clear
            body.addChild(pit)
            let depth = SKShapeNode(circleOfRadius: radius * 0.8)
            depth.fillColor = UIColor(hex: 0x29231F)
            depth.strokeColor = .clear
            depth.position = CGPoint(x: 0, y: -radius * 0.14)
            body.addChild(depth)
        } else {
            let ball = SKSpriteNode(texture: Self.ballTexture(radius: radius, skin: skin))
            ball.size = CGSize(width: radius * 2, height: radius * 2)
            body.addChild(ball)
            skin.decorate(body, radius: radius)

            let shine = SKShapeNode(ellipseOf: CGSize(width: radius * 0.5, height: radius * 0.32))
            shine.fillColor = UIColor.white.withAlphaComponent(0.6)
            shine.strokeColor = .clear
            shine.position = CGPoint(x: -radius * 0.38, y: radius * 0.52)
            shine.zRotation = 0.5
            body.addChild(shine)
        }
        let lightEyes = asHole || skin.darkBody

        eyes.position = CGPoint(x: 0, y: radius * 0.08)
        body.addChild(eyes)
        for side in [-1.0, 1.0] as [CGFloat] {
            let spot = CGPoint(x: side * radius * 0.3, y: 0)

            let open = SKNode()
            open.position = spot
            if lightEyes {
                let white = SKShapeNode(ellipseOf: CGSize(width: radius * 0.4, height: radius * 0.5))
                white.fillColor = .white
                white.strokeColor = .clear
                open.addChild(white)
            }
            let pupil = SKShapeNode(ellipseOf: CGSize(width: radius * 0.25, height: radius * 0.37))
            pupil.fillColor = Palette.hole
            pupil.strokeColor = .clear
            open.addChild(pupil)
            let glint = SKShapeNode(circleOfRadius: radius * 0.065)
            glint.fillColor = .white
            glint.strokeColor = .clear
            glint.position = CGPoint(x: radius * 0.04, y: radius * 0.07)
            open.addChild(glint)
            eyes.addChild(open)
            openEyes.append(open)

            closedEyes.append(arcEye(at: spot, bulgeUp: false, light: lightEyes))
            happyEyes.append(arcEye(at: spot, bulgeUp: true, light: lightEyes))
        }
        showMood()
        if faceless {
            eyes.isHidden = true
        } else {
            blinkForever()
        }
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    /// A curved line for an eye: bulging down when asleep or shy, up when happy.
    private func arcEye(at spot: CGPoint, bulgeUp: Bool, light: Bool) -> SKShapeNode {
        let w = radius * 0.17
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -w, y: 0))
        path.addQuadCurve(to: CGPoint(x: w, y: 0), control: CGPoint(x: 0, y: bulgeUp ? w * 1.3 : -w * 1.3))
        let eye = SKShapeNode(path: path)
        eye.strokeColor = light ? .white : Palette.hole
        eye.lineWidth = max(radius * 0.075, 1.5)
        eye.lineCap = .round
        eye.position = spot
        eyes.addChild(eye)
        return eye
    }

    private func showMood() {
        let open = mood == .awake || mood == .surprised
        openEyes.forEach { $0.isHidden = !open; $0.setScale(mood == .surprised ? 1.3 : 1) }
        closedEyes.forEach { $0.isHidden = !(mood == .asleep || mood == .shy) }
        happyEyes.forEach { $0.isHidden = mood != .happy }
        eyes.position = CGPoint(x: 0, y: radius * (mood == .asleep ? -0.02 : 0.08))
    }

    private func blinkForever() {
        let blink = SKAction.run { [weak self] in
            guard let self, self.mood == .awake else { return }
            for eye in self.openEyes {
                eye.run(.sequence([.scaleY(to: 0.1, duration: 0.05), .scaleY(to: 1, duration: 0.08)]))
            }
        }
        run(.repeatForever(.sequence([.wait(forDuration: 3.2, withRange: 2.4), blink])), withKey: "blink")
    }

    /// Glances toward where it is heading, then back to the middle.
    func look(_ dx: CGFloat, _ dy: CGFloat, hold: TimeInterval = 0.35) {
        let shift = CGPoint(x: dx * radius * 0.16, y: dy * radius * 0.12 + radius * 0.08)
        eyes.removeAction(forKey: "look")
        eyes.run(.sequence([
            .move(to: shift, duration: 0.06),
            .wait(forDuration: hold),
            .move(to: CGPoint(x: 0, y: radius * 0.08), duration: 0.2),
        ]), withKey: "look")
    }

    /// Stretches along the direction of travel as it sets off.
    func stretch(horizontal: Bool) {
        body.removeAction(forKey: "shape")
        let s: SKAction = horizontal ? .scaleX(to: 1.14, y: 0.9, duration: 0.06) : .scaleX(to: 0.9, y: 1.14, duration: 0.06)
        body.run(.sequence([s, .scale(to: 1, duration: 0.14)]), withKey: "shape")
    }

    /// Flattens against whatever it just hit.
    func squash(horizontal: Bool) {
        body.removeAction(forKey: "shape")
        let s: SKAction = horizontal ? .scaleX(to: 0.82, y: 1.12, duration: 0.05) : .scaleX(to: 1.12, y: 0.82, duration: 0.05)
        let back = SKAction.scale(to: 1, duration: 0.22)
        back.timingMode = .easeOut
        body.run(.sequence([s, back]), withKey: "shape")
    }

    /// A soft radial gradient: a warm highlight up and to the left, deeper at the rim.
    static func ballTexture(radius: CGFloat, skin: MarbleSkin = .current) -> SKTexture {
        let size = CGSize(width: radius * 2, height: radius * 2)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            let tones = skin.colors
            let colors = [tones.light.cgColor, tones.body.cgColor, tones.rim.cgColor] as CFArray
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.55, 1]) else { return }
            context.cgContext.addEllipse(in: CGRect(origin: .zero, size: size))
            context.cgContext.clip()
            context.cgContext.drawRadialGradient(
                gradient,
                startCenter: CGPoint(x: radius * 0.7, y: radius * 0.62), startRadius: 0,
                endCenter: CGPoint(x: radius, y: radius), endRadius: radius * 1.02,
                options: [.drawsAfterEndLocation]
            )
        }
        return SKTexture(image: image)
    }
}
