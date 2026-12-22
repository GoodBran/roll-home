import SpriteKit

/// Badges are enamel pins. The silhouette says what kind it is, so a wall of them reads at a glance.
enum BadgeFamily: CaseIterable {
    case milestones, boards, phone, mischief

    var title: String {
        switch self {
        case .milestones: return "Milestones"
        case .boards: return "Strange boards"
        case .phone: return "Phone tricks"
        case .mischief: return "Mischief"
        }
    }

    /// Light and dark ends of the metal rim.
    fileprivate var metal: (light: UInt32, mid: UInt32, dark: UInt32) {
        switch self {
        case .milestones: return (0xFFF0B8, 0xEDBB45, 0xB07A1C)
        case .boards: return (0xFFFFFF, 0xC3CCD6, 0x7F8C9C)
        case .phone: return (0xFFE3D0, 0xDF9A72, 0x9E5A3A)
        case .mischief: return (0xE6DCF7, 0xA993D6, 0x67519A)
        }
    }

    /// The silhouette, centred on zero with a reach of about `r`.
    fileprivate func outline(_ r: CGFloat) -> UIBezierPath {
        switch self {
        case .milestones: return Self.ripple(r, waves: 14, depth: 0.045)
        case .mischief: return Self.ripple(r, waves: 7, depth: 0.075)
        case .phone:
            let w = r * 1.66, h = r * 1.9
            return UIBezierPath(roundedRect: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), cornerRadius: r * 0.52)
        case .boards:
            // A hexagon with soft corners.
            let path = UIBezierPath()
            let corners = (0..<6).map { k -> CGPoint in
                let angle = CGFloat(k) * .pi / 3 - .pi / 2
                return CGPoint(x: cos(angle) * r * 1.04, y: sin(angle) * r * 1.04)
            }
            for k in 0..<6 {
                let corner = corners[k], before = corners[(k + 5) % 6], after = corners[(k + 1) % 6]
                func toward(_ p: CGPoint) -> CGPoint { CGPoint(x: corner.x + (p.x - corner.x) * 0.24, y: corner.y + (p.y - corner.y) * 0.24) }
                if k == 0 { path.move(to: toward(before)) } else { path.addLine(to: toward(before)) }
                path.addQuadCurve(to: toward(after), controlPoint: corner)
            }
            path.close()
            return path
        }
    }

    private static func ripple(_ r: CGFloat, waves: Int, depth: CGFloat) -> UIBezierPath {
        let path = UIBezierPath()
        for k in 0..<180 {
            let angle = CGFloat(k) / 180 * .pi * 2
            let reach = r * (1 - depth + depth * cos(angle * CGFloat(waves)))
            let point = CGPoint(x: sin(angle) * reach, y: -cos(angle) * reach)
            if k == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.close()
        return path
    }
}

extension Badge {
    var family: BadgeFamily {
        switch self {
        case .firstRoll, .somethingsOff, .mixedSignals, .halfwayHome, .homeSweetHome, .perfectionist, .speedrun: return .milestones
        case .tiltAWhirl, .shakeItOff, .hotAir, .peekaboo, .cameraShy, .patience, .outOfSight, .upsideDowner, .bellyUp,
             .powerNap, .ruleBreaker, .bigPicture: return .phone
        case .babySteps, .liarLiar, .lightsOut, .aroundTheWorld, .catchMe, .doubleTrouble, .roleReversal, .rollASix,
             .shadowBoxer, .contrarian, .pillowFight, .stickerShock, .origami: return .boards
        case .curious, .lightningFingers, .stubborn, .wrongWay, .neverGiveUp, .poke, .nightOwl: return .mischief
        }
    }

    /// The enamel's colour.
    fileprivate var enamel: UInt32 {
        switch self {
        case .firstRoll, .neverGiveUp, .roleReversal, .homeSweetHome: return 0x3E8E8C
        case .somethingsOff, .bigPicture, .doubleTrouble: return 0x7A62B8
        case .halfwayHome, .babySteps, .contrarian, .hotAir: return 0x5C9A5B
        case .perfectionist, .liarLiar, .shakeItOff, .curious: return 0x3F6FB0
        case .speedrun, .rollASix, .ruleBreaker, .wrongWay: return 0xC8483F
        case .mixedSignals, .pillowFight, .peekaboo: return 0xCF6A8E
        case .tiltAWhirl, .aroundTheWorld, .cameraShy: return 0x3C8FB8
        case .patience, .catchMe, .shadowBoxer: return 0xC4803A
        case .outOfSight, .bellyUp, .lightsOut, .nightOwl: return 0x3B4170
        case .upsideDowner, .stickerShock, .poke: return 0x4AA08A
        case .powerNap, .lightningFingers: return 0x5A4FA3
        case .origami, .stubborn: return 0x8B5E9E
        }
    }

    /// Milestones say what they are from the start. The rest stay secret until earned.
    var secret: Bool { family != .milestones || self == .somethingsOff }

    fileprivate func drawArt(_ pen: BadgePen) {
        switch self {
        case .firstRoll:
            pen.speedLines()
            pen.marble(at: 4, 0, r: 25, eyes: .happy)
        case .somethingsOff:
            pen.marble(at: -7, 7, r: 23, eyes: .sideways)
            pen.symbol("questionmark", 26, at: 20, -17, tilt: 0.25)
        case .mixedSignals: pen.symbol("arrow.triangle.swap", 42)
        case .halfwayHome: pen.symbol("flag.checkered", 40)
        case .homeSweetHome:
            pen.symbol("house.fill", 50, at: 0, -4)
            pen.marble(at: 0, 10, r: 11, eyes: .happy)
        case .perfectionist: pen.stars()
        case .speedrun: pen.symbol("stopwatch.fill", 46)

        case .babySteps: pen.symbol("shoeprints.fill", 42)
        case .liarLiar: pen.block(at: 0, 0, side: 42, eyes: true)
        case .lightsOut: pen.symbol("lightbulb.slash.fill", 42)
        case .aroundTheWorld: pen.symbol("globe.americas.fill", 48)
        case .catchMe:
            pen.hole(at: 13, 5, r: 17, eyes: false)
            pen.symbol("hare.fill", 32, at: -7, -8)
        case .doubleTrouble:
            pen.marble(at: 13, -9, r: 17, eyes: .awake)
            pen.marble(at: -11, 10, r: 19, eyes: .asleep)
        case .roleReversal: pen.hole(at: 0, 0, r: 27, eyes: true)
        case .rollASix: pen.symbol("die.face.6.fill", 46, tilt: 0.2)
        case .shadowBoxer:
            pen.shade(at: 9, 10, side: 33)
            pen.block(at: -8, -8, side: 33, eyes: false)
        case .contrarian: pen.symbol("signpost.right.and.left.fill", 42)
        case .pillowFight:
            pen.pillow()
            pen.marble(at: 0, -13, r: 16, eyes: .happy)
        case .stickerShock: pen.sticker()
        case .origami: pen.symbol("paperplane.fill", 42)

        case .tiltAWhirl: pen.symbol("iphone", 46, tilt: 0.42)
        case .shakeItOff: pen.symbol("iphone.radiowaves.left.and.right", 44)
        case .hotAir: pen.symbol("wind", 42)
        case .peekaboo:
            pen.marble(at: 0, -6, r: 24, eyes: .shy)
            pen.symbol("hand.raised.fingers.spread.fill", 24, at: -16, 14, tilt: -0.2)
            pen.symbol("hand.raised.fingers.spread.fill", 24, at: 16, 14, tilt: 0.2)
        case .cameraShy: pen.symbol("camera.fill", 42)
        case .patience: pen.symbol("hourglass", 44)
        case .outOfSight: pen.symbol("door.left.hand.open", 42)
        case .upsideDowner: pen.marble(at: 0, 0, r: 27, eyes: .wide, turned: .pi, smile: true)
        case .bellyUp: pen.symbol("moon.zzz.fill", 42)
        case .powerNap:
            pen.marble(at: 0, 9, r: 23, eyes: .asleep)
            pen.symbol("bolt.fill", 24, at: 0, -26)
        case .ruleBreaker: pen.symbol("arrow.counterclockwise", 42)
        case .bigPicture: pen.symbol("photo.fill", 40)

        case .curious:
            pen.marble(at: 0, 0, r: 25, eyes: .wide)
        case .lightningFingers: pen.symbol("bolt.fill", 48)
        case .stubborn: pen.marble(at: 0, 1, r: 27, eyes: .cross)
        case .wrongWay: pen.symbol("exclamationmark.triangle.fill", 42, at: 0, -3)
        case .neverGiveUp: pen.symbol("flame.fill", 46)
        case .poke:
            pen.marble(at: -3, -7, r: 22, eyes: .shy)
            pen.symbol("hand.point.up.left.fill", 28, at: 17, 18)
        case .nightOwl:
            pen.symbol("moon.fill", 40, at: -8, -8)
            pen.marble(at: 12, 11, r: 17, eyes: .wide)
        }
    }
}

/// Draws pictures on a pin. Positions and sizes are for a pin with a reach of 50.
private struct BadgePen {
    enum Eyes { case awake, wide, asleep, shy, happy, sideways, cross }
    let context: CGContext
    let unit: CGFloat
    let deep: UIColor

    private func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: UIColor) {
        color.setFill()
        UIBezierPath(ovalIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)).fill()
    }

    /// Runs `draw` in the pin's own units, moved to a spot.
    private func at(_ x: CGFloat, _ y: CGFloat, turned: CGFloat = 0, _ draw: () -> Void) {
        context.saveGState()
        context.scaleBy(x: unit, y: unit)
        context.translateBy(x: x, y: y)
        context.rotate(by: turned)
        draw()
        context.restoreGState()
    }

    /// A white symbol with a hard shadow in the enamel's deep shade.
    func symbol(_ name: String, _ size: CGFloat, at x: CGFloat = 0, _ y: CGFloat = 0, tilt: CGFloat = 0) {
        // Fit by the longer side, so every symbol carries the same weight.
        let config = UIImage.SymbolConfiguration(pointSize: 60, weight: .bold)
        guard let image = UIImage(systemName: name, withConfiguration: config) else {
            assertionFailure("Missing symbol \(name)")
            return
        }
        let scale = size * 1.12 / max(image.size.width, image.size.height)
        let rect = CGRect(x: -image.size.width * scale / 2, y: -image.size.height * scale / 2,
                          width: image.size.width * scale, height: image.size.height * scale)
        at(x, y + 2.6, turned: tilt) { image.withTintColor(deep, renderingMode: .alwaysOriginal).draw(in: rect) }
        at(x, y, turned: tilt) { image.withTintColor(UIColor(hex: 0xFFFBF2), renderingMode: .alwaysOriginal).draw(in: rect) }
    }

    func marble(at x: CGFloat, _ y: CGFloat, r: CGFloat, eyes: Eyes, turned: CGFloat = 0, smile: Bool = false) {
        at(x, y, turned: turned) {
            circle(0, turned == 0 ? 2.6 : -2.6, r, deep)
            context.saveGState()
            UIBezierPath(ovalIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2)).addClip()
            fill(radial: [0xFFB49C, 0xF2785C, 0xD4573A], from: CGPoint(x: -r * 0.35, y: -r * 0.45), reach: r * 1.55)
            // The stripe that shows it rolling.
            let stripe = UIBezierPath()
            stripe.move(to: CGPoint(x: -r * 0.2, y: -r * 1.1))
            stripe.addQuadCurve(to: CGPoint(x: r * 1.1, y: r * 0.35), controlPoint: CGPoint(x: r * 0.25, y: r * 0.05))
            stripe.lineWidth = r * 0.24
            UIColor(hex: 0xFFC49A, alpha: 0.55).setStroke()
            stripe.stroke()
            context.restoreGState()
            circle(-r * 0.42, -r * 0.55, r * 0.16, UIColor.white.withAlphaComponent(0.8))
            drawEyes(eyes, r: r, ink: UIColor(hex: 0x3B2A26), white: false)
            if smile {
                let mouth = UIBezierPath(arcCenter: CGPoint(x: 0, y: r * 0.25), radius: r * 0.3, startAngle: 0.15 * .pi, endAngle: 0.85 * .pi, clockwise: true)
                mouth.lineWidth = r * 0.11
                mouth.lineCapStyle = .round
                UIColor(hex: 0x3B2A26).setStroke()
                mouth.stroke()
            }
        }
    }

    func hole(at x: CGFloat, _ y: CGFloat, r: CGFloat, eyes: Bool) {
        at(x, y) {
            circle(0, 2.6, r, deep)
            circle(0, 0, r, UIColor(hex: 0xFFFBF2))
            circle(0, 0, r * 0.84, UIColor(hex: 0x3B342E))
            circle(0, r * 0.12, r * 0.66, UIColor(hex: 0x231E1A))
            if eyes { drawEyes(.awake, r: r, ink: UIColor(hex: 0x231E1A), white: true) }
        }
    }

    private func drawEyes(_ eyes: Eyes, r: CGFloat, ink: UIColor, white: Bool) {
        for side in [-1, 1] as [CGFloat] {
            let x = side * r * 0.34
            func oval(_ dx: CGFloat, _ dy: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: UIColor) {
                color.setFill()
                UIBezierPath(ovalIn: CGRect(x: x + (dx - w / 2) * r, y: (dy - h / 2) * r, width: w * r, height: h * r)).fill()
            }
            func arc(up: Bool) {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: x - r * 0.19, y: -r * 0.02))
                path.addQuadCurve(to: CGPoint(x: x + r * 0.19, y: -r * 0.02), controlPoint: CGPoint(x: x, y: r * (up ? -0.3 : 0.26)))
                path.lineWidth = r * 0.11
                path.lineCapStyle = .round
                ink.setStroke()
                path.stroke()
            }
            switch eyes {
            case .happy: arc(up: true)
            case .asleep, .shy: arc(up: false)
            case .awake, .wide, .sideways, .cross:
                let big: CGFloat = eyes == .wide ? 1.35 : 1
                let look: CGFloat = eyes == .sideways ? 0.09 : 0
                if white || eyes != .awake { oval(0, -0.05, 0.42 * big, 0.52 * big, .white) }
                oval(look, -0.03, 0.25 * big, 0.36 * big, ink)
                oval(look + 0.05, -0.11, 0.09 * big, 0.11 * big, .white)
                if eyes == .cross {
                    let brow = UIBezierPath()
                    brow.move(to: CGPoint(x: x - side * r * 0.24, y: -r * 0.2))
                    brow.addLine(to: CGPoint(x: x + side * r * 0.27, y: -r * 0.46))
                    brow.lineWidth = r * 0.13
                    brow.lineCapStyle = .round
                    ink.setStroke()
                    brow.stroke()
                }
            }
        }
    }

    func block(at x: CGFloat, _ y: CGFloat, side: CGFloat, eyes: Bool) {
        at(x, y) {
            let rect = CGRect(x: -side / 2, y: -side / 2, width: side, height: side)
            deep.setFill()
            UIBezierPath(roundedRect: rect.offsetBy(dx: 0, dy: 3.4), cornerRadius: side * 0.22).fill()
            UIColor(hex: 0xFFFBF2).setFill()
            UIBezierPath(roundedRect: rect, cornerRadius: side * 0.22).fill()
            if eyes { drawEyes(.sideways, r: side * 0.56, ink: UIColor(hex: 0x3B342E), white: true) }
        }
    }

    func shade(at x: CGFloat, _ y: CGFloat, side: CGFloat) {
        at(x, y) {
            deep.setFill()
            UIBezierPath(roundedRect: CGRect(x: -side / 2, y: -side / 2, width: side, height: side), cornerRadius: side * 0.22).fill()
        }
    }

    func pillow() {
        func shape(_ dy: CGFloat, _ color: UIColor) {
            at(0, 15 + dy) {
                let path = UIBezierPath()
                // Pinched corners, a plump middle and a dent where the marble lands.
                path.move(to: CGPoint(x: -26, y: -8))
                path.addQuadCurve(to: CGPoint(x: 0, y: -4), controlPoint: CGPoint(x: -14, y: -14))
                path.addQuadCurve(to: CGPoint(x: 26, y: -8), controlPoint: CGPoint(x: 14, y: -14))
                path.addQuadCurve(to: CGPoint(x: 26, y: 10), controlPoint: CGPoint(x: 23, y: 1))
                path.addQuadCurve(to: CGPoint(x: -26, y: 10), controlPoint: CGPoint(x: 0, y: 18))
                path.addQuadCurve(to: CGPoint(x: -26, y: -8), controlPoint: CGPoint(x: -23, y: 1))
                path.lineWidth = 4
                path.lineJoinStyle = .round
                color.setFill()
                color.setStroke()
                path.fill()
                path.stroke()
            }
        }
        shape(3, deep)
        shape(0, UIColor(hex: 0xFFFBF2))
    }

    /// A board peeling up at the corner, with the real hole underneath.
    func sticker() {
        block(at: 0, 0, side: 46, eyes: false)
        at(0, 0) {
            circle(-6, -6, 9, UIColor(hex: 0x3B342E))
            deep.setFill()
            let under = UIBezierPath()
            under.move(to: CGPoint(x: 24, y: -1))
            under.addLine(to: CGPoint(x: 24, y: 27))
            under.addLine(to: CGPoint(x: -1, y: 27))
            under.close()
            under.fill()
            UIColor(hex: 0xF2785C).setFill()
            let curl = UIBezierPath()
            curl.move(to: CGPoint(x: 24, y: -1))
            curl.addQuadCurve(to: CGPoint(x: -1, y: 24), controlPoint: CGPoint(x: 9, y: 9))
            curl.addQuadCurve(to: CGPoint(x: 1, y: 1), controlPoint: CGPoint(x: 3, y: 12))
            curl.addQuadCurve(to: CGPoint(x: 24, y: -1), controlPoint: CGPoint(x: 12, y: 3))
            curl.close()
            curl.fill()
        }
    }

    func stars() {
        symbol("star.fill", 22, at: -20, 9, tilt: -0.25)
        symbol("star.fill", 22, at: 20, 9, tilt: 0.25)
        symbol("star.fill", 36, at: 0, -7)
    }

    func speedLines() {
        at(0, 0) {
            UIColor.white.withAlphaComponent(0.85).setStroke()
            for (y, length) in [(-12, 9), (0, 14), (12, 9)] as [(CGFloat, CGFloat)] {
                let line = UIBezierPath()
                line.move(to: CGPoint(x: -26, y: y))
                line.addLine(to: CGPoint(x: -26 - length, y: y))
                line.lineWidth = 3.4
                line.lineCapStyle = .round
                line.stroke()
            }
        }
    }

    func fill(radial colors: [UInt32], from center: CGPoint, reach: CGFloat) {
        let list = colors.map { UIColor(hex: $0).cgColor } as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: list, locations: nil) else { return }
        context.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: reach, options: .drawsAfterEndLocation)
    }
}

/// How a pin looks: earned in full colour, or an empty mould that may show how far along it is.
enum BadgeState: Hashable {
    case earned
    case locked(progress: Double?)
}

@MainActor private var badgeTextures: [String: SKTexture] = [:]

/// A pin as a sprite. `radius` is the reach of its silhouette.
@MainActor
func badgeNode(_ badge: Badge, radius: CGFloat, state: BadgeState) -> SKSpriteNode {
    let side = radius * 2.7
    let key = "\(badge.rawValue).\(radius).\(state)"
    let texture = badgeTextures[key] ?? {
        let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { renderer in
            renderer.cgContext.translateBy(x: side / 2, y: side / 2)
            drawPin(badge, radius: radius, state: state, in: renderer.cgContext)
        }
        let made = SKTexture(image: image)
        badgeTextures[key] = made
        return made
    }()
    return SKSpriteNode(texture: texture, size: CGSize(width: side, height: side))
}

private func drawPin(_ badge: Badge, radius r: CGFloat, state: BadgeState, in context: CGContext) {
    let family = badge.family
    let earned = state == .earned
    let rim = family.outline(r)
    let well = family.outline(r * 0.83)
    let base = UIColor(hex: badge.enamel)

    func gradient(_ colors: [UIColor], _ from: CGPoint, _ to: CGPoint) {
        guard let blend = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors.map(\.cgColor) as CFArray, locations: nil) else { return }
        context.drawLinearGradient(blend, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    func clipped(_ path: UIBezierPath, _ draw: () -> Void) {
        context.saveGState()
        path.addClip()
        draw()
        context.restoreGState()
    }
    func shifted(_ path: UIBezierPath, _ dy: CGFloat) -> UIBezierPath {
        let copy = path.copy() as! UIBezierPath
        copy.apply(CGAffineTransform(translationX: 0, y: dy))
        return copy
    }

    // Milestones hang on a ribbon.
    if family == .milestones {
        for side in [-1, 1] as [CGFloat] {
            let tail = UIBezierPath()
            tail.move(to: CGPoint(x: side * r * 0.08, y: r * 0.6))
            tail.addLine(to: CGPoint(x: side * r * 0.62, y: r * 0.6))
            tail.addLine(to: CGPoint(x: side * r * 0.74, y: r * 1.27))
            tail.addLine(to: CGPoint(x: side * r * 0.45, y: r * 1.13))
            tail.addLine(to: CGPoint(x: side * r * 0.22, y: r * 1.3))
            tail.close()
            (earned ? UIColor(hex: side < 0 ? 0xE0644A : 0xC9512F) : UIColor(hex: side < 0 ? 0xD6CCBD : 0xCBC0B0)).setFill()
            tail.fill()
        }
    }

    guard earned else {
        // An empty mould: pressed into the paper, waiting for its enamel.
        UIColor(hex: 0xCFC4B4).setFill()
        shifted(rim, r * 0.09).fill()
        UIColor(hex: 0xE9E1D5).setFill()
        rim.fill()
        UIColor(hex: 0xC9BDAC).setFill()
        well.fill()
        clipped(well) {
            UIColor(hex: 0xDDD3C5).setFill()
            shifted(well, r * 0.07).fill()
        }
        let symbol = badge.secret ? "questionmark" : ["mixedSignals": "arrow.triangle.swap", "halfwayHome": "flag.checkered",
                                                      "homeSweetHome": "house.fill", "perfectionist": "star.fill",
                                                      "speedrun": "stopwatch.fill"][badge.rawValue] ?? "circle.fill"
        let config = UIImage.SymbolConfiguration(pointSize: r * 0.7, weight: .heavy)
        if let image = UIImage(systemName: symbol, withConfiguration: config)?.withTintColor(UIColor(hex: 0xA99C8A), renderingMode: .alwaysOriginal) {
            image.draw(at: CGPoint(x: -image.size.width / 2, y: -image.size.height / 2))
        }
        if case .locked(let progress?) = state, progress > 0 {
            let ring = UIBezierPath(arcCenter: .zero, radius: r * 0.7, startAngle: -.pi / 2,
                                    endAngle: -.pi / 2 + .pi * 2 * CGFloat(min(1, progress)), clockwise: true)
            ring.lineWidth = r * 0.11
            ring.lineCapStyle = .round
            Palette.star.setStroke()
            ring.stroke()
        }
        return
    }

    // Metal: a lip below, then a rim that catches light from the top left.
    let metal = family.metal
    UIColor(hex: metal.dark).setFill()
    shifted(rim, r * 0.1).fill()
    clipped(rim) {
        gradient([UIColor(hex: metal.light), UIColor(hex: metal.mid), UIColor(hex: metal.mid).withBrightness(0.9), UIColor(hex: metal.light)],
                 CGPoint(x: -r * 0.7, y: -r * 0.9), CGPoint(x: r * 0.8, y: r))
    }
    UIColor(hex: metal.dark).setFill()
    family.outline(r * 0.86).fill()

    // Enamel, lighter toward the top, with a pattern for each family.
    clipped(well) {
        gradient([base.mixed(with: .white, 0.24), base, base.withBrightness(0.8)], CGPoint(x: 0, y: -r * 0.8), CGPoint(x: 0, y: r * 0.85))
        UIColor.white.withAlphaComponent(0.09).setFill()
        UIColor.white.withAlphaComponent(0.13).setStroke()
        switch family {
        case .milestones:
            for k in 0..<12 where k % 2 == 0 {
                let ray = UIBezierPath()
                ray.move(to: .zero)
                ray.addArc(withCenter: .zero, radius: r, startAngle: CGFloat(k) * .pi / 6, endAngle: CGFloat(k + 1) * .pi / 6, clockwise: true)
                ray.close()
                ray.fill()
            }
        case .boards:
            let grid = UIBezierPath()
            for k in -2...2 {
                let at = (CGFloat(k) + 0.5) * r * 0.42
                grid.move(to: CGPoint(x: at, y: -r)); grid.addLine(to: CGPoint(x: at, y: r))
                grid.move(to: CGPoint(x: -r, y: at)); grid.addLine(to: CGPoint(x: r, y: at))
            }
            grid.lineWidth = r * 0.025
            grid.stroke()
        case .phone:
            for k in 1...3 {
                let ring = UIBezierPath(arcCenter: CGPoint(x: 0, y: r * 0.9), radius: CGFloat(k) * r * 0.52, startAngle: 0, endAngle: .pi * 2, clockwise: true)
                ring.lineWidth = r * 0.09
                ring.stroke()
            }
        case .mischief:
            for row in -3...3 {
                for column in -3...3 {
                    let x = (CGFloat(column) + (row % 2 == 0 ? 0 : 0.5)) * r * 0.36, y = CGFloat(row) * r * 0.3
                    UIBezierPath(ovalIn: CGRect(x: x - r * 0.05, y: y - r * 0.05, width: r * 0.1, height: r * 0.1)).fill()
                }
            }
        }
    }

    badge.drawArt(BadgePen(context: context, unit: r / 50, deep: base.withBrightness(0.58)))

    // Glass over the top.
    clipped(well) {
        UIColor.white.withAlphaComponent(0.13).setFill()
        UIBezierPath(ovalIn: CGRect(x: -r * 1.25, y: -r * 1.55, width: r * 2.1, height: r * 1.5)).fill()
    }
}

extension UIColor {
    /// This colour with some of another stirred in.
    func mixed(with other: UIColor, _ amount: CGFloat) -> UIColor {
        var a: (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0), b = a
        getRed(&a.0, green: &a.1, blue: &a.2, alpha: &a.3)
        other.getRed(&b.0, green: &b.1, blue: &b.2, alpha: &b.3)
        return UIColor(red: a.0 + (b.0 - a.0) * amount, green: a.1 + (b.1 - a.1) * amount, blue: a.2 + (b.2 - a.2) * amount, alpha: a.3)
    }
}
