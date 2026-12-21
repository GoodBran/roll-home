import SpriteKit

/// Marble looks, unlocked by collecting badges. Purely cosmetic.
enum MarbleSkin: String, CaseIterable {
    case classic, golf, moon, beach, bowling, gold

    var name: String {
        switch self {
        case .classic: return "Classic"
        case .golf: return "Golf Ball"
        case .moon: return "Moon"
        case .beach: return "Beach Ball"
        case .bowling: return "Bowling Ball"
        case .gold: return "Gold"
        }
    }

    /// Badges needed to unlock it.
    var badgesNeeded: Int {
        switch self {
        case .classic: return 0
        case .golf: return 4
        case .moon: return 8
        case .beach: return 13
        case .bowling: return 19
        case .gold: return 27
        }
    }

    /// Highlight, body and rim colours for the ball's gradient.
    var colors: (light: UIColor, body: UIColor, rim: UIColor) {
        switch self {
        case .classic: return (UIColor(hex: 0xFFA48A), Palette.marble, Palette.marbleEdge)
        case .golf: return (.white, UIColor(hex: 0xF4F1EA), UIColor(hex: 0xCFC8BC))
        case .moon: return (UIColor(hex: 0xF1EEE6), UIColor(hex: 0xCFCAC0), UIColor(hex: 0xA29C91))
        case .beach: return (UIColor(hex: 0x9ED8D3), UIColor(hex: 0x4FB0A9), UIColor(hex: 0x2F7F7A))
        case .bowling: return (UIColor(hex: 0x6D7895), UIColor(hex: 0x3B4560), UIColor(hex: 0x232A3D))
        case .gold: return (UIColor(hex: 0xFFF0B0), UIColor(hex: 0xE8BE45), UIColor(hex: 0xB98A1E))
        }
    }

    /// Whether the eyes need light colours to show up.
    var darkBody: Bool { self == .bowling }

    var unlocked: Bool { Badges.count >= badgesNeeded }

    static var current: MarbleSkin {
        get {
            let skin = MarbleSkin(rawValue: UserDefaults.standard.string(forKey: "skin.marble") ?? "") ?? .classic
            return skin.unlocked ? skin : .classic
        }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "skin.marble") }
    }

    /// Markings drawn on the ball, under the eyes.
    func decorate(_ body: SKNode, radius r: CGFloat) {
        func dot(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: UIColor) {
            let spot = SKShapeNode(circleOfRadius: r * size)
            spot.fillColor = color
            spot.strokeColor = .clear
            spot.position = CGPoint(x: r * x, y: r * y)
            body.addChild(spot)
        }
        switch self {
        case .classic:
            break
        case .golf:
            for (x, y) in [(-0.55, 0.05), (0.55, 0.05), (-0.3, -0.45), (0.3, -0.45), (0, -0.7), (-0.7, -0.35), (0.7, -0.35), (0, 0.62), (0.45, 0.5)] {
                dot(x, y, 0.07, UIColor(hex: 0xDAD3C6))
            }
        case .moon:
            dot(-0.45, -0.35, 0.2, UIColor(hex: 0xB9B3A8))
            dot(0.5, -0.4, 0.13, UIColor(hex: 0xB9B3A8))
            dot(0.4, 0.5, 0.1, UIColor(hex: 0xB9B3A8))
        case .beach:
            let band = SKShapeNode(rectOf: CGSize(width: r * 2, height: r * 0.42))
            band.fillColor = UIColor(hex: 0xFFF4E2)
            band.strokeColor = .clear
            band.zRotation = -0.5
            let crop = SKCropNode()
            let mask = SKShapeNode(circleOfRadius: r * 0.98)
            mask.fillColor = .white
            crop.maskNode = mask
            crop.addChild(band)
            body.addChild(crop)
        case .bowling:
            dot(0.35, 0.55, 0.1, UIColor(hex: 0x161B28))
            dot(0.6, 0.3, 0.1, UIColor(hex: 0x161B28))
            dot(0.62, -0.05, 0.1, UIColor(hex: 0x161B28))
        case .gold:
            dot(0.45, -0.5, 0.06, UIColor.white.withAlphaComponent(0.8))
        }
    }
}

/// Board colours, unlocked by collecting badges.
enum BoardTheme: String, CaseIterable {
    /// Follows the chapter: sugar cubes in the kitchen, hedges in the garden, and so on.
    case chapter, cream, wood, felt, night

    var name: String {
        switch self {
        case .chapter: return "Chapters"
        case .cream: return "Cream"
        case .wood: return "Wood"
        case .felt: return "Felt"
        case .night: return "Night"
        }
    }

    var badgesNeeded: Int {
        switch self {
        case .chapter, .cream: return 0
        case .wood: return 6
        case .felt: return 16
        case .night: return 23
        }
    }

    var board: UIColor {
        switch self {
        case .chapter: return Chapter.current.board
        case .cream: return UIColor(hex: 0xE6DED1)
        case .wood: return UIColor(hex: 0xDDB98D)
        case .felt: return UIColor(hex: 0x7FAE8C)
        case .night: return UIColor(hex: 0x3A4157)
        }
    }

    var side: UIColor {
        switch self {
        case .chapter: return Chapter.current.side
        case .cream: return UIColor(hex: 0xD6CBBA)
        case .wood: return UIColor(hex: 0xB98E5E)
        case .felt: return UIColor(hex: 0x5E8C6B)
        case .night: return UIColor(hex: 0x262B3B)
        }
    }

    var block: UIColor {
        switch self {
        case .chapter: return Chapter.current.block
        case .cream: return UIColor(hex: 0xCDBFAA)
        case .wood: return UIColor(hex: 0xA97A4C)
        case .felt: return UIColor(hex: 0xEFE6D2)
        case .night: return UIColor(hex: 0x5C6584)
        }
    }

    var blockEdge: UIColor {
        switch self {
        case .chapter: return Chapter.current.blockEdge
        case .cream: return UIColor(hex: 0xB9AA93)
        case .wood: return UIColor(hex: 0x86582E)
        case .felt: return UIColor(hex: 0xC9BC9F)
        case .night: return UIColor(hex: 0x434B66)
        }
    }

    var holeRim: UIColor {
        switch self {
        case .chapter: return Chapter.current.holeRim
        case .cream: return UIColor(hex: 0xD3C7B5)
        case .wood: return UIColor(hex: 0xC69F70)
        case .felt: return UIColor(hex: 0x6A9877)
        case .night: return UIColor(hex: 0x56607C)
        }
    }

    var unlocked: Bool { Badges.count >= badgesNeeded }

    static var current: BoardTheme {
        get {
            // The chapter look arrived as the new default: older choices are set aside once.
            let defaults = UserDefaults.standard
            if !defaults.bool(forKey: "skin.board.chapters") {
                defaults.set(true, forKey: "skin.board.chapters")
                defaults.removeObject(forKey: "skin.board")
            }
            let theme = BoardTheme(rawValue: UserDefaults.standard.string(forKey: "skin.board") ?? "") ?? .chapter
            return theme.unlocked ? theme : .chapter
        }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "skin.board") }
    }
}
