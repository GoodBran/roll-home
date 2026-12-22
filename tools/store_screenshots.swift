// Draws the App Store screenshots from Design/AppStore/Captures.
// swift tools/store_screenshots.swift
import AppKit

let size = CGSize(width: 1206, height: 2622)
let folder = URL(fileURLWithPath: "Design/AppStore")

struct Shot {
    let file: String, capture: String, title: String
    let top: Int, bottom: Int
    var ink = 0xFFFFFF
}

let shots = [
    Shot(file: "1-play", capture: "play", title: "Swipe. Roll.\nHome.", top: 0xF58A6C, bottom: 0xE35B45),
    Shot(file: "2-arrows", capture: "arrows", title: "Don’t trust\nthe arrows.", top: 0x5C64B8, bottom: 0x343A78),
    Shot(file: "3-dark", capture: "dark", title: "Or the\nlights.", top: 0x35322E, bottom: 0x141210),
    Shot(file: "4-stage", capture: "stage", title: "Or the\ngame.", top: 0xC23A50, bottom: 0x7C1A30),
    Shot(file: "5-levels", capture: "map", title: "63 levels.\n7 strange places.", top: 0x6FAE56, bottom: 0x44803A),
    Shot(file: "6-badges", capture: "badges", title: "39 badges\nto earn.", top: 0xF2C252, bottom: 0xE09A2C, ink: 0x4A3420),
]

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func rounded(_ points: CGFloat) -> NSFont {
    let base = NSFont.systemFont(ofSize: points, weight: .black)
    return NSFont(descriptor: base.fontDescriptor.withDesign(.rounded)!, size: points)!
}

for shot in shots {
    // No alpha channel: App Store Connect refuses transparent screenshots.
    let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.interpolationQuality = .high
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    NSGradient(starting: color(shot.bottom), ending: color(shot.top))!.draw(in: CGRect(origin: .zero, size: size), angle: 90)

    // Soft circles, like the ones behind the home screen.
    for (x, y, r) in [(150, 2380, 260), (1130, 2050, 330), (60, 1500, 210), (1180, 700, 260)] as [(CGFloat, CGFloat, CGFloat)] {
        color(shot.ink == 0xFFFFFF ? 0xFFFFFF : 0xFFF3C4).withAlphaComponent(0.09).setFill()
        NSBezierPath(ovalIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)).fill()
    }

    // The largest headline that fits the width.
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    style.lineHeightMultiple = 0.92
    var points: CGFloat = 168
    func headline() -> NSAttributedString {
        NSAttributedString(string: shot.title, attributes: [.font: rounded(points), .foregroundColor: color(shot.ink), .paragraphStyle: style, .kern: -points * 0.02])
    }
    while headline().size().width > size.width - 130 { points -= 2 }
    let text = headline(), height = text.size().height
    text.draw(in: CGRect(x: 0, y: 2370 - height / 2 - 30, width: size.width, height: height))

    // The phone, running off the bottom edge.
    let capture = NSImage(contentsOf: folder.appending(path: "Captures/\(shot.capture).png"))!
    let width: CGFloat = 980, bezel: CGFloat = 26
    let screen = CGRect(x: (size.width - width) / 2, y: 2045 - width * size.height / size.width, width: width, height: width * size.height / size.width)
    let body = NSBezierPath(roundedRect: screen.insetBy(dx: -bezel, dy: -bezel), xRadius: 150, yRadius: 150)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -24), blur: 70, color: NSColor.black.withAlphaComponent(0.38).cgColor)
    color(0x17161A).setFill()
    body.fill()
    context.restoreGState()
    NSColor.white.withAlphaComponent(0.22).setStroke()
    body.lineWidth = 4
    body.stroke()
    context.saveGState()
    NSBezierPath(roundedRect: screen, xRadius: 126, yRadius: 126).addClip()
    capture.draw(in: screen)
    context.restoreGState()

    let output = folder.appending(path: "Screenshots/\(shot.file).png")
    try NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!.write(to: output)
    print(output.lastPathComponent)
}
