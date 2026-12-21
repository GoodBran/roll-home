import SpriteKit

/// Wanted-poster palette: parchment, ink, stamp red and sheriff-badge mustard.
enum Theme {
    static let paper = UIColor(red: 0.96, green: 0.90, blue: 0.79, alpha: 1)
    static let ink = UIColor(red: 0.17, green: 0.11, blue: 0.08, alpha: 1)
    static let fadedInk = UIColor(red: 0.17, green: 0.11, blue: 0.08, alpha: 0.6)
    static let red = UIColor(red: 0.80, green: 0.22, blue: 0.18, alpha: 1)
    static let mustard = UIColor(red: 0.90, green: 0.66, blue: 0.16, alpha: 1)
    static let green = UIColor(red: 0.18, green: 0.55, blue: 0.36, alpha: 1)
    static let night = UIColor(red: 0.11, green: 0.13, blue: 0.24, alpha: 1)
    static let stone = UIColor(red: 0.78, green: 0.76, blue: 0.70, alpha: 1)
    static let iron = UIColor(red: 0.22, green: 0.22, blue: 0.24, alpha: 1)
    static let skin = UIColor(red: 0.96, green: 0.76, blue: 0.60, alpha: 1)

    static let heavy = "AvenirNext-Heavy"
    static let bold = "AvenirNext-Bold"
    static let medium = "AvenirNext-DemiBold"
}

func makeLabel(
    _ text: String,
    size: CGFloat,
    color: UIColor = Theme.ink,
    font: String = Theme.heavy,
    width: CGFloat? = nil
) -> SKLabelNode {
    let label = SKLabelNode(fontNamed: font)
    label.text = text
    label.fontSize = size
    label.fontColor = color
    label.horizontalAlignmentMode = .center
    label.verticalAlignmentMode = .center
    if let width {
        label.numberOfLines = 0
        label.preferredMaxLayoutWidth = width
        label.lineBreakMode = .byWordWrapping
    }
    return label
}

func makeBox(
    _ size: CGSize,
    radius: CGFloat = 12,
    fill: UIColor,
    stroke: UIColor = Theme.ink,
    line: CGFloat = 3
) -> SKShapeNode {
    let box = SKShapeNode(rectOf: size, cornerRadius: radius)
    box.fillColor = fill
    box.strokeColor = stroke
    box.lineWidth = line
    return box
}

func makeCircle(_ radius: CGFloat, fill: UIColor, stroke: UIColor = Theme.ink, line: CGFloat = 3) -> SKShapeNode {
    let circle = SKShapeNode(circleOfRadius: radius)
    circle.fillColor = fill
    circle.strokeColor = stroke
    circle.lineWidth = line
    return circle
}

/// A cartoon key, about 70 points long, pointing right.
func makeKey(color: UIColor = Theme.mustard) -> SKNode {
    let key = SKNode()
    let bow = makeCircle(14, fill: color, line: 2.5)
    bow.position = CGPoint(x: -22, y: 0)
    let hole = makeCircle(5, fill: Theme.stone, line: 2)
    bow.addChild(hole)
    let shaft = makeBox(CGSize(width: 44, height: 9), radius: 3, fill: color, line: 2.5)
    shaft.position = CGPoint(x: 12, y: 0)
    for (i, h) in [CGFloat(10), 7].enumerated() {
        let tooth = makeBox(CGSize(width: 6, height: h), radius: 1, fill: color, line: 2)
        tooth.position = CGPoint(x: 26 + CGFloat(i) * 9, y: -4 - h / 2)
        key.addChild(tooth)
    }
    key.addChild(shaft)
    key.addChild(bow)
    return key
}

extension CGPoint {
    func distance(to other: CGPoint) -> CGFloat {
        hypot(x - other.x, y - other.y)
    }
}
