import SpriteKit

/// Each chapter has its own tray, pieces and backdrop.
enum Chapter: Int, CaseIterable {
    case kitchen, garden, desk, bath, night, trust

    private static let originalChapterSize = 9

    /// The chapter a level (0-based) belongs to.
    static func of(index: Int) -> Chapter {
        Chapter(rawValue: min(max(index, 0) / originalChapterSize, allCases.count - 1)) ?? .kitchen
    }

    /// The chapter on screen. Under the "Chapters" board theme the board takes its colours.
    static var current = Chapter.kitchen

    var name: String {
        switch self {
        case .kitchen: return "Kitchen"
        case .garden: return "Garden"
        case .desk: return "Desk"
        case .bath: return "Bath"
        case .night: return "Night Sky"
        case .trust: return "Trust Issues"
        }
    }

    /// An SF Symbol for the chapter's sign on the level map.
    var symbol: String {
        switch self {
        case .kitchen: return "fork.knife"
        case .garden: return "leaf.fill"
        case .desk: return "pencil"
        case .bath: return "drop.fill"
        case .night: return "moon.stars.fill"
        case .trust: return "theatermasks.fill"
        }
    }

    /// Level indices (0-based) in this chapter.
    var indices: Range<Int> {
        let start = rawValue * Chapter.originalChapterSize
        return start..<(start + (self == .trust ? Trick.allCases.count : Chapter.originalChapterSize))
    }

    var isDark: Bool { self == .night || self == .trust }

    // Board: a tiled counter, a lawn, a sheet of paper, bathroom tiles, the night sky.
    var board: UIColor {
        switch self {
        case .kitchen: return UIColor(hex: 0xEEF2F1)
        case .garden: return UIColor(hex: 0xB5D18E)
        case .desk: return UIColor(hex: 0xFBF8F0)
        case .bath: return UIColor(hex: 0xD9EEF0)
        case .night: return UIColor(hex: 0x343A5C)
        case .trust: return UIColor(hex: 0x483764)
        }
    }

    var side: UIColor {
        switch self {
        case .kitchen: return UIColor(hex: 0xC4D0D0)
        case .garden: return UIColor(hex: 0x86A862)
        case .desk: return UIColor(hex: 0xD6CBB4)
        case .bath: return UIColor(hex: 0xA8CCD1)
        case .night: return UIColor(hex: 0x1F2338)
        case .trust: return UIColor(hex: 0x271938)
        }
    }

    // Blocks: sugar cubes, hedges, erasers, soap bars, moon rock.
    var block: UIColor {
        switch self {
        case .kitchen: return UIColor(hex: 0xFFFDF9)
        case .garden: return UIColor(hex: 0x6C9C4C)
        case .desk: return UIColor(hex: 0xF2A7A1)
        case .bath: return UIColor(hex: 0xF6DDE8)
        case .night: return UIColor(hex: 0x7076A8)
        case .trust: return UIColor(hex: 0xAC92DE)
        }
    }

    var blockEdge: UIColor {
        switch self {
        case .kitchen: return UIColor(hex: 0xD5CEC2)
        case .garden: return UIColor(hex: 0x4D7A37)
        case .desk: return UIColor(hex: 0xCF7F7A)
        case .bath: return UIColor(hex: 0xD9B6C8)
        case .night: return UIColor(hex: 0x4D5283)
        case .trust: return UIColor(hex: 0x7658A5)
        }
    }

    var holeRim: UIColor {
        switch self {
        case .kitchen: return UIColor(hex: 0xB2BCBF)
        case .garden: return UIColor(hex: 0x9A7853)
        case .desk: return UIColor(hex: 0xD3C8B5)
        case .bath: return UIColor(hex: 0xB7C5CA)
        case .night: return UIColor(hex: 0x7A80B9)
        case .trust: return UIColor(hex: 0xF5B577)
        }
    }

    /// Faint marks on the open floor: tile lines, grass, ruled lines, tiles, stars.
    var floorMark: UIColor {
        switch self {
        case .kitchen: return UIColor(hex: 0xCAD6D6)
        case .garden: return UIColor(hex: 0x93B56C)
        case .desk: return UIColor(hex: 0xB3CBE6)
        case .bath: return UIColor(hex: 0xBCDCE1)
        case .night: return UIColor(hex: 0x8A91C4)
        case .trust: return UIColor(hex: 0x745892)
        }
    }

    // Behind the board: a warm kitchen, a green garden, a wooden desk, a pale bathroom, the night.
    var backTop: UIColor {
        switch self {
        case .kitchen: return UIColor(hex: 0xF8F3EA)
        case .garden: return UIColor(hex: 0xF3F5E6)
        case .desk: return UIColor(hex: 0xE9D7BB)
        case .bath: return UIColor(hex: 0xF0F7F8)
        case .night: return UIColor(hex: 0x2B304B)
        case .trust: return UIColor(hex: 0x352048)
        }
    }

    var backBottom: UIColor {
        switch self {
        case .kitchen: return UIColor(hex: 0xEDE3D3)
        case .garden: return UIColor(hex: 0xE1E9CB)
        case .desk: return UIColor(hex: 0xD8BF9A)
        case .bath: return UIColor(hex: 0xDCEAED)
        case .night: return UIColor(hex: 0x181B2C)
        case .trust: return UIColor(hex: 0x1B112F)
        }
    }

    /// Text over the backdrop.
    var ink: UIColor { isDark ? UIColor(hex: 0xEDEBF7) : (self == .desk ? UIColor(hex: 0x5A4632) : Palette.text) }
    var faintInk: UIColor { isDark ? UIColor(hex: 0xA4A8CC) : (self == .desk ? UIColor(hex: 0x8E765A) : Palette.faintText) }
}

/// A chapter's backdrop: its colours from top to bottom, with a few faint marks of the place.
func chapterBackdrop(_ chapter: Chapter, size: CGSize) -> SKNode {
    let image = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 256)).image { context in
        let colors = [chapter.backTop.cgColor, chapter.backBottom.cgColor] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) else { return }
        context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 256), options: [])
    }
    let sprite = SKSpriteNode(texture: SKTexture(image: image), size: size)
    sprite.anchorPoint = .zero
    sprite.zPosition = -100
    if chapter.isDark {
        // A few stars in the sky behind the board.
        var seed = UInt64(7)
        func next() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat(seed >> 33) / CGFloat(UInt32.max >> 1)
        }
        for _ in 0..<40 {
            let star = SKShapeNode(circleOfRadius: 0.8 + next() * 1.4)
            star.fillColor = UIColor.white.withAlphaComponent(0.25 + next() * 0.5)
            star.strokeColor = .clear
            star.position = CGPoint(x: next() * size.width, y: next() * size.height)
            sprite.addChild(star)
            if next() < 0.3 {
                star.run(.repeatForever(.sequence([
                    .fadeAlpha(to: 0.15, duration: 1 + Double(next()) * 2), .fadeAlpha(to: 0.8, duration: 1 + Double(next()) * 2),
                ])))
            }
        }
    }
    return sprite
}
