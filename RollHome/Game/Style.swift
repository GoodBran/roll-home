import SpriteKit

/// Soft, calm palette: the game should look like any relaxing puzzle game.
enum Palette {
    static let background = UIColor(hex: 0xF3EEE6)
    // The board's colours follow the chosen board theme.
    static var board: UIColor { BoardTheme.current.board }
    static var boardSide: UIColor { BoardTheme.current.side }
    static var block: UIColor { BoardTheme.current.block }
    static var blockEdge: UIColor { BoardTheme.current.blockEdge }
    static let hole = UIColor(hex: 0x3B342E)
    static var holeRim: UIColor { BoardTheme.current.holeRim }
    static let marble = UIColor(hex: 0xF2785C)
    static let marbleEdge = UIColor(hex: 0xD9603F)
    static let text = UIColor(hex: 0x5A524A)
    static let faintText = UIColor(hex: 0x796F66)
    static let star = UIColor(hex: 0xE3B341)
    static let starEmpty = UIColor(hex: 0xDDD3C5)
    static let accent = UIColor(hex: 0x4F8A8B)
    static let tile = UIColor.white
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

func roundedFont(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
    let base = UIFont.systemFont(ofSize: size, weight: weight)
    guard let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
    return UIFont(descriptor: descriptor, size: size)
}

/// A label in the system rounded font. Set `string` to change the text.
final class TextNode: SKLabelNode {
    private let pointSize: CGFloat
    private let weight: UIFont.Weight
    var textColor: UIColor {
        didSet { render() }
    }

    var string: String {
        didSet { render() }
    }

    init(_ text: String, size: CGFloat, weight: UIFont.Weight = .semibold, color: UIColor = Palette.text) {
        pointSize = size
        self.weight = weight
        textColor = color
        string = text
        super.init()
        horizontalAlignmentMode = .center
        verticalAlignmentMode = .baseline
        render()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    /// Centres on the capitals, so a "g" or "p" does not lift the word above its neighbours.
    private func render() {
        let font = roundedFont(pointSize, weight)
        attributedText = NSAttributedString(
            string: string,
            attributes: [.font: font, .foregroundColor: textColor, .baselineOffset: -font.capHeight / 2]
        )
    }
}

/// An SF Symbol drawn as a sprite.
func symbolSprite(_ name: String, size: CGFloat, color: UIColor = Palette.text) -> SKSpriteNode {
    let config = UIImage.SymbolConfiguration(pointSize: size, weight: .semibold)
    guard let symbol = UIImage(systemName: name, withConfiguration: config)?
        .withTintColor(color, renderingMode: .alwaysOriginal) else { return SKSpriteNode() }
    let image = UIGraphicsImageRenderer(size: symbol.size).image { _ in symbol.draw(at: .zero) }
    return SKSpriteNode(texture: SKTexture(image: image))
}

func starNode(radius: CGFloat, filled: Bool) -> SKShapeNode {
    let path = CGMutablePath()
    for i in 0..<10 {
        let r = i % 2 == 0 ? radius : radius * 0.48
        let angle = CGFloat.pi / 2 + CGFloat(i) * .pi / 5
        let point = CGPoint(x: cos(angle) * r, y: sin(angle) * r)
        if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
    }
    path.closeSubpath()
    let star = SKShapeNode(path: path)
    star.fillColor = filled ? Palette.star : Palette.starEmpty
    star.strokeColor = .clear
    return star
}

/// A rounded pill button with a darker lip underneath, like a pressable candy.
func makeButton(_ title: String, width: CGFloat = 200, color: UIColor = Palette.accent) -> SKNode {
    let node = SKNode()
    let lip = SKShapeNode(rectOf: CGSize(width: width, height: 54), cornerRadius: 27)
    lip.fillColor = color.withBrightness(0.8)
    lip.strokeColor = .clear
    lip.position = CGPoint(x: 0, y: -4)
    node.addChild(lip)
    let shape = SKShapeNode(rectOf: CGSize(width: width, height: 54), cornerRadius: 27)
    shape.fillColor = color
    shape.strokeColor = .clear
    node.addChild(shape)
    node.addChild(TextNode(title, size: 20, weight: .bold, color: .white))
    return node
}

/// A white round icon button with a soft shadow, for the top bars.
func circleButton(_ symbol: String, radius: CGFloat = 21, symbolSize: CGFloat = 17) -> SKNode {
    let node = SKNode()
    let shadow = SKShapeNode(circleOfRadius: radius)
    shadow.fillColor = Palette.blockEdge.withAlphaComponent(0.35)
    shadow.strokeColor = .clear
    shadow.position = CGPoint(x: 0, y: -2.5)
    node.addChild(shadow)
    let face = SKShapeNode(circleOfRadius: radius)
    face.fillColor = Palette.tile
    face.strokeColor = .clear
    node.addChild(face)
    let icon = symbolSprite(symbol, size: symbolSize)
    icon.name = "icon"
    node.addChild(icon)
    return node
}

/// A gentle press: shrink and spring back.
func pressPulse(_ node: SKNode) {
    node.removeAction(forKey: "press")
    node.run(.sequence([.scale(to: 0.88, duration: 0.05), .scale(to: 1.04, duration: 0.09), .scale(to: 1, duration: 0.07)]), withKey: "press")
}

/// A warm paper backdrop: lighter at the top, a touch deeper at the bottom.
func backdrop(size: CGSize) -> SKSpriteNode {
    let image = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 256)).image { context in
        let colors = [UIColor(hex: 0xF8F4ED).cgColor, UIColor(hex: 0xEEE6D9).cgColor] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) else { return }
        context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 256), options: [])
    }
    let sprite = SKSpriteNode(texture: SKTexture(image: image), size: size)
    sprite.anchorPoint = .zero
    sprite.zPosition = -100
    return sprite
}

/// Share one soft dot instead of tessellating new circles at every impact.
@MainActor private let puffTexture: SKTexture = {
    let size = CGSize(width: 20, height: 20)
    let image = UIGraphicsImageRenderer(size: size).image { context in
        context.cgContext.setFillColor(UIColor.white.cgColor)
        context.cgContext.fillEllipse(in: CGRect(origin: .zero, size: size))
    }
    return SKTexture(image: image)
}()

/// Little puffs where the marble hits something.
@MainActor
func dustPuff(at point: CGPoint, in parent: SKNode, toward dx: CGFloat, _ dy: CGFloat, size: CGFloat) {
    guard !UIAccessibility.isReduceMotionEnabled else { return }
    for i in 0..<4 {
        let diameter = size * CGFloat.random(in: 0.13...0.21)
        let puff = SKSpriteNode(texture: puffTexture, size: CGSize(width: diameter, height: diameter))
        puff.alpha = 0.64
        puff.position = point
        puff.zPosition = 19
        parent.addChild(puff)
        // Spread sideways from the impact, back toward where the marble came from.
        let spread = CGFloat(i) - 1.5
        let mx = -dx * size * 0.35 + dy * spread * size * 0.3
        let my = -dy * size * 0.35 + dx * spread * size * 0.3
        let move = SKAction.moveBy(x: mx, y: my, duration: 0.3)
        move.timingMode = .easeOut
        puff.run(.sequence([.group([move, .fadeOut(withDuration: 0.3), .scale(to: 0.4, duration: 0.3)]), .removeFromParent()]))
    }
}

/// Paper confetti falling over the whole screen.
func confetti(in parent: SKNode, size: CGSize) {
    let colors = [Palette.marble, Palette.star, Palette.accent, UIColor(hex: 0x8FB8DE), UIColor(hex: 0xB79CD6)]
    for i in 0..<46 {
        let piece = SKShapeNode(rectOf: CGSize(width: CGFloat.random(in: 6...10), height: CGFloat.random(in: 10...15)), cornerRadius: 2)
        piece.fillColor = colors[i % colors.count]
        piece.strokeColor = .clear
        piece.position = CGPoint(x: CGFloat.random(in: 0...size.width), y: size.height + CGFloat.random(in: 10...160))
        piece.zRotation = CGFloat.random(in: 0...(.pi))
        piece.zPosition = 5
        parent.addChild(piece)
        let fall = SKAction.moveBy(x: CGFloat.random(in: -60...60), y: -(size.height + 220), duration: Double.random(in: 2.2...3.4))
        fall.timingMode = .easeIn
        let spin = SKAction.rotate(byAngle: CGFloat.random(in: -8...8), duration: 3)
        let flutter = SKAction.repeatForever(.sequence([.scaleX(to: 0.2, duration: 0.25), .scaleX(to: 1, duration: 0.25)]))
        piece.run(flutter)
        piece.run(.sequence([.group([fall, spin]), .removeFromParent()]))
    }
}

extension CGPoint {
    func distance(to other: CGPoint) -> CGFloat {
        hypot(x - other.x, y - other.y)
    }
}

extension SKNode {
    /// True if a point in the parent's coordinates lands on this node, with some extra slop for fingers.
    func hit(_ point: CGPoint, slop: CGFloat = 12) -> Bool {
        calculateAccumulatedFrame().insetBy(dx: -slop, dy: -slop).contains(point)
    }
}
