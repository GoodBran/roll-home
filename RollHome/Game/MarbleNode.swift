import SpriteKit
import simd

/// The marble: a soft glossy ball with two little eyes. It blinks, looks where it is
/// rolling, sleeps, squeezes its eyes shut when shy and smiles on the way into the hole.
/// Every level has the same marble, so its moods never give a twist away early.
final class MarbleNode: SKNode {
    enum Mood { case awake, asleep, shy, happy, surprised }

    let radius: CGFloat
    /// Squash and stretch apply here, so the shadow stays put on the board.
    private let body = SKNode()
    private let eyes = SKNode()
    private var sockets: [SKNode] = []
    private var openEyes: [SKNode] = []
    private var closedEyes: [SKShapeNode] = []
    private var happyEyes: [SKShapeNode] = []
    /// The glass keeps its orientation between rolls. The face looks up again at rest.
    private var surface: SKSpriteNode?
    private var spin = simd_quatf(real: 1, imag: .zero)
    private var faceSpin = simd_quatf(real: 1, imag: .zero)
    private var turning = false
    private let orientation = SKAttributeValue(vectorFloat4: SIMD4<Float>(0, 0, 0, 1))
    private var lastSpot: CGPoint?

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
            buildSurface(skin: skin)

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
            let socket = SKNode()
            socket.position.x = side * radius * 0.3
            eyes.addChild(socket)
            sockets.append(socket)

            let open = SKNode()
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
            socket.addChild(open)
            openEyes.append(open)

            closedEyes.append(arcEye(in: socket, bulgeUp: false, light: lightEyes))
            happyEyes.append(arcEye(in: socket, bulgeUp: true, light: lightEyes))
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
    private func arcEye(in socket: SKNode, bulgeUp: Bool, light: Bool) -> SKShapeNode {
        let w = radius * 0.17
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -w, y: 0))
        path.addQuadCurve(to: CGPoint(x: w, y: 0), control: CGPoint(x: 0, y: bulgeUp ? w * 1.3 : -w * 1.3))
        let eye = SKShapeNode(path: path)
        eye.strokeColor = light ? .white : Palette.hole
        eye.lineWidth = max(radius * 0.075, 1.5)
        eye.lineCap = .round
        socket.addChild(eye)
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

    // MARK: Rolling

    /// Project a single skin onto a sphere. Fade the markings at the rim so the
    /// base gradient supplies the edge shading without a crop or tiled sprites.
    private static let rollingShader: SKShader = {
        let shader = SKShader(source: """
        void main() {
            vec2 p = v_tex_coord * 2.0 - 1.0;
            float z = sqrt(max(0.0, 1.0 - dot(p, p)));
            vec3 n = vec3(p, z);
            vec4 q = a_orientation;
            vec3 t = 2.0 * cross(q.xyz, n);
            vec3 local = n + q.w * t + cross(q.xyz, t);
            vec2 uv = vec2(atan(local.x, local.z), asin(clamp(local.y, -1.0, 1.0)));
            uv = fract(uv / 3.14159265 + 0.5);
            gl_FragColor = texture2D(u_texture, uv) * v_color_mix.a * smoothstep(0.12, 0.82, z);
        }
        """)
        shader.attributes = [SKAttribute(name: "a_orientation", type: .vectorFloat4)]
        return shader
    }()

    private func buildSurface(skin: MarbleSkin) {
        let texture = Self.surfaceTexture(radius: radius, tile: radius * .pi, skin: skin)
        let layer = SKSpriteNode(texture: texture, size: CGSize(width: radius * 2, height: radius * 2))
        layer.shader = Self.rollingShader
        layer.setValue(orientation, forAttribute: "a_orientation")
        body.addChild(layer)
        surface = layer
    }

    /// Free motion and the home demo supply positions rather than grid paths.
    func rollWith(_ mover: SKNode) {
        let spot = mover.position
        defer { lastSpot = spot }
        guard let last = lastSpot else { return }
        let dx = spot.x - last.x, dy = spot.y - last.y
        let distance = hypot(dx, dy)
        guard distance > 0.05, distance < radius * 3 else { settleFace(); return }
        roll(dx: dx, dy: dy)
    }

    /// No-slip rolling. The axis is perpendicular to travel, including when the
    /// character itself is upside down. Rotate texture samples in reverse.
    func roll(dx: CGFloat, dy: CGFloat) {
        guard let surface else { return }
        let distance = hypot(dx, dy)
        guard distance > 0 else { return }
        let c = cos(zRotation), s = sin(zRotation)
        let axis = SIMD3<Float>(Float((s * dx - c * dy) / distance), Float((c * dx + s * dy) / distance), 0)
        let turn = simd_quatf(angle: Float(distance / radius), axis: axis)
        spin = (turn * spin).normalized
        orientation.vectorFloat4Value = spin.inverse.vector
        surface.setValue(orientation, forAttribute: "a_orientation")
        guard !eyes.isHidden, !UIAccessibility.isReduceMotionEnabled else { return }
        if !turning { removeAction(forKey: "settleFace"); turning = true }
        faceSpin = (turn * faceSpin).normalized
        projectEyes()
    }

    private func projectEyes() {
        for (i, socket) in sockets.enumerated() {
            let p = faceSpin.act(SIMD3<Float>(i == 0 ? -0.3 : 0.3, 0, sqrt(0.91)))
            let z = max(0, CGFloat(p.z))
            // Foreshorten each eye at the limb, then hide it on the far side.
            socket.alpha = min(1, z * 4)
            socket.position = CGPoint(x: radius * CGFloat(p.x) - eyes.position.x * (1 - z),
                                      y: radius * CGFloat(p.y) - eyes.position.y * (1 - z))
            socket.xScale = CGFloat(sqrt(max(0, 1 - p.x * p.x))) / sqrt(0.91)
            socket.yScale = CGFloat(sqrt(max(0, 1 - p.y * p.y)))
        }
    }

    func settleFace() {
        guard turning else { return }
        turning = false
        let start = faceSpin
        let up = simd_quatf(real: 1, imag: .zero)
        let duration = 0.13
        let settle = SKAction.customAction(withDuration: duration) { [weak self] _, time in
            guard let self else { return }
            let t = min(1, Float(time / duration))
            self.faceSpin = simd_slerp(start, up, t * (2 - t))
            self.projectEyes()
        }
        run(settle, withKey: "settleFace")
    }

    /// A square of the skin's markings that tiles without seams: each mark is drawn again
    /// across every edge it crosses.
    static func surfaceTexture(radius r: CGFloat, tile: CGFloat, skin: MarbleSkin) -> SKTexture {
        let size = CGSize(width: tile, height: tile)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            let cg = context.cgContext
            func wrapped(_ draw: (CGPoint) -> Void) {
                for dx in [-tile, 0, tile] {
                    for dy in [-tile, 0, tile] { draw(CGPoint(x: dx, y: dy)) }
                }
            }
            func dot(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: UIColor) {
                cg.setFillColor(color.cgColor)
                wrapped { shift in
                    cg.fillEllipse(in: CGRect(x: x * tile + shift.x - r * size, y: y * tile + shift.y - r * size, width: r * size * 2, height: r * size * 2))
                }
            }
            func band(_ width: CGFloat, _ color: UIColor) {
                // Corner to corner, so it meets itself across the edges.
                cg.setStrokeColor(color.cgColor)
                cg.setLineWidth(width)
                wrapped { shift in
                    cg.move(to: CGPoint(x: shift.x, y: shift.y))
                    cg.addLine(to: CGPoint(x: shift.x + tile, y: shift.y + tile))
                    cg.strokePath()
                }
            }
            switch skin {
            case .classic:
                // A curved ribbon and uneven bubbles make rotation visible at game scale.
                cg.setLineWidth(r * 0.26)
                cg.setStrokeColor(UIColor(hex: 0xFFE8AF, alpha: 0.48).cgColor)
                wrapped { shift in
                    cg.move(to: CGPoint(x: shift.x, y: shift.y + tile * 0.45))
                    cg.addCurve(to: CGPoint(x: shift.x + tile, y: shift.y + tile * 0.45),
                                control1: CGPoint(x: shift.x + tile * 0.4, y: shift.y - tile * 0.22),
                                control2: CGPoint(x: shift.x + tile * 0.6, y: shift.y + tile * 1.12))
                    cg.strokePath()
                }
                dot(0.18, 0.5, 0.23, .white.withAlphaComponent(0.34))
                dot(0.65, 0.23, 0.16, skin.colors.rim.withAlphaComponent(0.6))
                dot(0.53, 0.75, 0.12, .white.withAlphaComponent(0.46))
            case .golf:
                let dimple = UIColor(hex: 0xCFC7B8)
                for row in 0..<4 {
                    for col in 0..<4 {
                        dot((CGFloat(col) + (row % 2 == 0 ? 0.25 : 0.75)) / 4, (CGFloat(row) + 0.5) / 4, 0.07, dimple)
                    }
                }
            case .moon:
                let crater = UIColor(hex: 0x9F978B)
                dot(0.22, 0.3, 0.2, crater)
                dot(0.7, 0.22, 0.13, crater)
                dot(0.62, 0.72, 0.16, crater)
                dot(0.15, 0.8, 0.09, crater)
            case .beach:
                band(r * 0.5, UIColor(hex: 0xFFF4E2))
            case .bowling:
                let hole = UIColor(hex: 0x161B28)
                dot(0.3, 0.3, 0.1, hole)
                dot(0.42, 0.42, 0.1, hole)
                dot(0.24, 0.48, 0.1, hole)
            case .gold:
                let sparkle = UIColor.white.withAlphaComponent(0.75)
                dot(0.3, 0.25, 0.06, sparkle)
                dot(0.75, 0.6, 0.05, sparkle)
                dot(0.2, 0.75, 0.04, sparkle)
            }
        }
        return SKTexture(image: image)
    }

    /// Glances toward where it is heading, then back to the middle.
    func look(_ dx: CGFloat, _ dy: CGFloat, hold: TimeInterval = 0.35) {
        let shift = CGPoint(x: dx * radius * 0.16, y: dy * radius * 0.12 + radius * 0.08)
        eyes.removeAction(forKey: "look")
        eyes.run(.sequence([
            .move(to: shift, duration: 0.035),
            .wait(forDuration: hold),
            .move(to: CGPoint(x: 0, y: radius * 0.08), duration: 0.2),
        ]), withKey: "look")
    }

    /// Stretches along the direction of travel as it sets off.
    func stretch(horizontal: Bool) {
        body.removeAction(forKey: "shape")
        let s: SKAction = horizontal ? .scaleX(to: 1.08, y: 0.94, duration: 0.035) : .scaleX(to: 0.94, y: 1.08, duration: 0.035)
        body.run(.sequence([s, .scale(to: 1, duration: 0.09)]), withKey: "shape")
    }

    /// Flattens against whatever it just hit.
    func squash(horizontal: Bool) {
        body.removeAction(forKey: "shape")
        let s: SKAction = horizontal ? .scaleX(to: 0.89, y: 1.07, duration: 0.035) : .scaleX(to: 1.07, y: 0.89, duration: 0.035)
        let back = SKAction.scale(to: 1, duration: 0.12)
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
