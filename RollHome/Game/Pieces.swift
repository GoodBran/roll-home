import SpriteKit

/// The die on dice levels: a soft red cube showing its top face. It tumbles a cell at a time.
final class DieNode: SKNode {
    let side: CGFloat
    private let body = SKNode()
    private let pips = SKNode()

    init(side: CGFloat, top: Int) {
        self.side = side
        super.init()
        let shadow = SKShapeNode(ellipseOf: CGSize(width: side * 1.05, height: side * 0.5))
        shadow.fillColor = UIColor.black.withAlphaComponent(0.13)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: side * 0.08, y: -side * 0.42)
        shadow.zPosition = -1
        addChild(shadow)
        addChild(body)
        let rect = CGRect(x: -side / 2, y: -side / 2, width: side, height: side)
        let edge = SKShapeNode(rect: rect.offsetBy(dx: 0, dy: -side * 0.08), cornerRadius: side * 0.24)
        edge.fillColor = Palette.marbleEdge
        edge.strokeColor = .clear
        body.addChild(edge)
        let face = SKShapeNode(rect: rect, cornerRadius: side * 0.24)
        face.fillColor = Palette.marble
        face.strokeColor = .clear
        body.addChild(face)
        let shine = SKShapeNode(rect: CGRect(x: -side * 0.32, y: side * 0.24, width: side * 0.4, height: side * 0.1), cornerRadius: side * 0.05)
        shine.fillColor = UIColor.white.withAlphaComponent(0.35)
        shine.strokeColor = .clear
        body.addChild(shine)
        body.addChild(pips)
        show(top)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    /// Draws the pips for a face, 1 to 6.
    func show(_ value: Int) {
        pips.removeAllChildren()
        let o = side * 0.24
        let spots: [CGPoint]
        switch value {
        case 1: spots = [.zero]
        case 2: spots = [CGPoint(x: -o, y: o), CGPoint(x: o, y: -o)]
        case 3: spots = [CGPoint(x: -o, y: o), .zero, CGPoint(x: o, y: -o)]
        case 4: spots = [CGPoint(x: -o, y: o), CGPoint(x: o, y: o), CGPoint(x: -o, y: -o), CGPoint(x: o, y: -o)]
        case 5: spots = [CGPoint(x: -o, y: o), CGPoint(x: o, y: o), .zero, CGPoint(x: -o, y: -o), CGPoint(x: o, y: -o)]
        default: spots = [CGPoint(x: -o, y: o), CGPoint(x: o, y: o), CGPoint(x: -o, y: 0), CGPoint(x: o, y: 0), CGPoint(x: -o, y: -o), CGPoint(x: o, y: -o)]
        }
        for spot in spots {
            let pip = SKShapeNode(circleOfRadius: side * 0.085)
            pip.fillColor = .white
            pip.strokeColor = .clear
            pip.position = spot
            pips.addChild(pip)
        }
    }

    /// Tips over one edge: flattens toward the move, swaps the face, springs back.
    func tumble(_ direction: Direction, to value: Int, duration: TimeInterval) {
        let horizontal = direction.step.dc != 0
        let flat: SKAction = horizontal ? .scaleX(to: 0.25, duration: duration * 0.45) : .scaleY(to: 0.25, duration: duration * 0.45)
        let back: SKAction = horizontal ? .scaleX(to: 1, duration: duration * 0.55) : .scaleY(to: 1, duration: duration * 0.55)
        back.timingMode = .easeOut
        body.removeAllActions()
        body.run(.sequence([flat, .run { [weak self] in self?.show(value) }, back]))
    }

    /// A rattle in place: the hole won't take it.
    func rattle() {
        body.run(.sequence([
            .rotate(toAngle: 0.18, duration: 0.05), .rotate(toAngle: -0.18, duration: 0.08),
            .rotate(toAngle: 0.1, duration: 0.06), .rotate(toAngle: 0, duration: 0.06),
        ]))
    }
}

/// A plump pillow that fills a cell.
func pillowNode(size: CGSize) -> SKNode {
    let node = SKNode()
    let rect = CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)
    let radius = min(size.width, size.height) * 0.38
    let under = SKShapeNode(rect: rect.offsetBy(dx: 0, dy: -3), cornerRadius: radius)
    under.fillColor = UIColor(hex: 0xDCCFBD)
    under.strokeColor = .clear
    node.addChild(under)
    let face = SKShapeNode(rect: rect, cornerRadius: radius)
    face.fillColor = UIColor(hex: 0xFBF6EE)
    face.strokeColor = UIColor(hex: 0xE4D8C6)
    face.lineWidth = 1.5
    node.addChild(face)
    let seam = SKShapeNode(path: CGPath(roundedRect: rect.insetBy(dx: size.width * 0.14, dy: size.height * 0.14),
                                        cornerWidth: radius * 0.6, cornerHeight: radius * 0.6, transform: nil)
        .copy(dashingWithPhase: 0, lengths: [4, 3]))
    seam.strokeColor = UIColor(hex: 0xD9CBB6)
    seam.lineWidth = 1.2
    node.addChild(seam)
    let dent = SKShapeNode(circleOfRadius: min(size.width, size.height) * 0.05)
    dent.fillColor = UIColor(hex: 0xE4D8C6)
    dent.strokeColor = .clear
    node.addChild(dent)
    return node
}

/// A friendly floor arrow: a pale tile with an arrow on it.
func arrowTile(size: CGSize, pointing direction: Direction) -> SKNode {
    let node = SKNode()
    let tile = SKShapeNode(rectOf: CGSize(width: size.width * 0.84, height: size.height * 0.84), cornerRadius: min(size.width, size.height) * 0.2)
    tile.fillColor = UIColor.white.withAlphaComponent(0.42)
    tile.strokeColor = .clear
    node.addChild(tile)
    let name: String
    switch direction {
    case .up: name = "arrow.up"
    case .down: name = "arrow.down"
    case .left: name = "arrow.left"
    case .right: name = "arrow.right"
    }
    let arrow = symbolSprite(name, size: min(size.width, size.height) * 0.44, color: Palette.blockEdge)
    node.addChild(arrow)
    return node
}
