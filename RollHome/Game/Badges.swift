import SpriteKit

/// Collectible badges. Most are earned by seeing through a twist; a few reward stubbornness,
/// curiosity or playing at odd hours. A locked badge shows a teaser, which doubles as a
/// gentle hint for the level it belongs to.
enum Badge: String, CaseIterable {
    case curious, firstRoll, somethingsOff, tiltAWhirl, shakeItOff, hotAir, peekaboo, cameraShy
    case patience, outOfSight, upsideDowner, bellyUp, powerNap, ruleBreaker, babySteps, liarLiar
    case lightsOut, aroundTheWorld, catchMe, doubleTrouble, roleReversal, rollASix, shadowBoxer, contrarian
    case pillowFight, stickerShock, bigPicture, origami, mixedSignals, halfwayHome, homeSweetHome
    case perfectionist, speedrun, lightningFingers, stubborn, wrongWay, neverGiveUp, poke, nightOwl

    var title: String {
        switch self {
        case .curious: return "Curious"
        case .firstRoll: return "First Roll"
        case .somethingsOff: return "Something's Off"
        case .tiltAWhirl: return "Tilt-a-Whirl"
        case .shakeItOff: return "Shake It Off"
        case .hotAir: return "Hot Air"
        case .peekaboo: return "Peekaboo"
        case .cameraShy: return "Camera Shy"
        case .patience: return "Patience Is a Virtue"
        case .outOfSight: return "Out of Sight"
        case .upsideDowner: return "Upside Downer"
        case .bellyUp: return "Belly Up"
        case .powerNap: return "Power Nap"
        case .ruleBreaker: return "Rule Breaker"
        case .babySteps: return "Baby Steps"
        case .liarLiar: return "Liar, Liar"
        case .lightsOut: return "Lights Out"
        case .aroundTheWorld: return "Around the World"
        case .catchMe: return "Catch Me If You Can"
        case .doubleTrouble: return "Double Trouble"
        case .roleReversal: return "Role Reversal"
        case .rollASix: return "Roll a Six"
        case .shadowBoxer: return "Shadow Boxer"
        case .contrarian: return "Contrarian"
        case .pillowFight: return "Pillow Fight"
        case .stickerShock: return "Sticker Shock"
        case .bigPicture: return "The Big Picture"
        case .origami: return "Origami"
        case .mixedSignals: return "Mixed Signals"
        case .halfwayHome: return "Halfway Home"
        case .homeSweetHome: return "Home Sweet Home"
        case .perfectionist: return "Perfectionist"
        case .speedrun: return "Speedrun"
        case .lightningFingers: return "Lightning Fingers"
        case .stubborn: return "Stubborn"
        case .wrongWay: return "Wrong Way"
        case .neverGiveUp: return "Never Give Up"
        case .poke: return "Poke"
        case .nightOwl: return "Night Owl"
        }
    }

    /// What it was for, shown once earned.
    var earned: String {
        switch self {
        case .curious: return "Opened the badge room."
        case .firstRoll: return "Rolled the marble home for the first time."
        case .somethingsOff: return "Noticed the controls weren't quite right."
        case .tiltAWhirl: return "Steered by tilting the whole phone."
        case .shakeItOff: return "Woke the marble with a good shake."
        case .hotAir: return "Blew the marble uphill."
        case .peekaboo: return "Covered the phone so the shy marble could go home."
        case .cameraShy: return "Caught the marble on camera."
        case .patience: return "Waited for the marble to trust you."
        case .outOfSight: return "Left the app and came back to a different game."
        case .upsideDowner: return "Played with the phone upside down."
        case .bellyUp: return "Woke the marble in the dark."
        case .powerNap: return "Recharged a sleepy marble."
        case .ruleBreaker: return "Used restart to unlock the marble."
        case .babySteps: return "Got home one tiny step at a time."
        case .liarLiar: return "Rolled through a fake block."
        case .lightsOut: return "Found the way home in the dark."
        case .aroundTheWorld: return "Rolled off one edge and in at the other."
        case .catchMe: return "Caught a hole that kept running away."
        case .doubleTrouble: return "Took turns with two marbles."
        case .roleReversal: return "Steered the hole to the marble."
        case .rollASix: return "Got the die home showing a six."
        case .shadowBoxer: return "Bumped into a shadow and won anyway."
        case .contrarian: return "Went against the arrows."
        case .pillowFight: return "Bounced home off a pillow."
        case .stickerShock: return "Peeled the board like a sticker."
        case .bigPicture: return "Turned the phone to see the whole board."
        case .origami: return "Folded the board in half."
        case .mixedSignals: return "Beat every level with lying controls."
        case .halfwayHome: return "Finished half the levels."
        case .homeSweetHome: return "Finished every level."
        case .perfectionist: return "Three stars on 10 levels."
        case .speedrun: return "Three stars on every level."
        case .lightningFingers: return "Finished a level in under half its gold time."
        case .stubborn: return "Swiped 25 times at a marble that wouldn't budge."
        case .wrongWay: return "Bumped into walls 15 times in one level."
        case .neverGiveUp: return "Restarted the same level 5 times in a row."
        case .poke: return "Poked the marble 10 times. It forgives you."
        case .nightOwl: return "Finished a level between midnight and 4 a.m."
        }
    }

    /// A teaser while locked. For the twist badges it is also a quiet hint.
    var teaser: String {
        switch self {
        case .curious: return "Have a look around."
        case .firstRoll: return "Every journey starts with one swipe."
        case .somethingsOff: return "That went well. Probably."
        case .tiltAWhirl: return "Careful with that glass of water."
        case .shakeItOff: return "Some dreams survive a gentle knock."
        case .hotAir: return "A dandelion would love it here."
        case .peekaboo: return "Even marbles get stage fright."
        case .cameraShy: return "One for the scrapbook."
        case .patience: return "Good things take their time."
        case .outOfSight: return "It has plans for when the coast is clear."
        case .upsideDowner: return "Odd place for a smile."
        case .bellyUp: return "A little midnight in the afternoon."
        case .powerNap: return "It's been a long journey on one little spark."
        case .ruleBreaker: return "Old habits come in handy."
        case .babySteps: return "Every little bit counts."
        case .liarLiar: return "It looked solid from here."
        case .lightsOut: return "You know the way by heart. Right?"
        case .aroundTheWorld: return "What a small world."
        case .catchMe: return "There's a rhythm to the chase."
        case .doubleTrouble: return "Someone's always tired."
        case .roleReversal: return "Familiar faces in strange places."
        case .rollASix: return "A very exclusive club."
        case .shadowBoxer: return "High noon would make this easier."
        case .contrarian: return "Who drew this map?"
        case .pillowFight: return "A soft spot for surprises."
        case .stickerShock: return "That finish looks almost too perfect."
        case .bigPicture: return "A little too much scenery."
        case .origami: return "Two distant places share a line."
        case .mixedSignals: return "Find your bearings in every strange place."
        case .halfwayHome: return "Keep rolling."
        case .homeSweetHome: return "Go all the way home."
        case .perfectionist: return "Collect lots of three-star finishes."
        case .speedrun: return "Collect every star there is."
        case .lightningFingers: return "Be very, very quick."
        case .stubborn: return "Try, try and try again."
        case .wrongWay: return "Walls are not doors."
        case .neverGiveUp: return "Some levels deserve another go."
        case .poke: return "The opening act is ticklish."
        case .nightOwl: return "Still awake?"
        }
    }

    var symbol: String {
        switch self {
        case .curious: return "eye.fill"
        case .firstRoll: return "circle.fill"
        case .somethingsOff: return "questionmark"
        case .tiltAWhirl: return "iphone"
        case .shakeItOff: return "iphone.radiowaves.left.and.right"
        case .hotAir: return "wind"
        case .peekaboo: return "hand.raised.fill"
        case .cameraShy: return "camera.fill"
        case .patience: return "hourglass"
        case .outOfSight: return "eye.slash.fill"
        case .upsideDowner: return "arrow.up.arrow.down"
        case .bellyUp: return "moon.zzz.fill"
        case .powerNap: return "bolt.fill"
        case .ruleBreaker: return "arrow.counterclockwise"
        case .babySteps: return "shoeprints.fill"
        case .liarLiar: return "theatermasks.fill"
        case .lightsOut: return "lightbulb.slash.fill"
        case .aroundTheWorld: return "globe.americas.fill"
        case .catchMe: return "hare.fill"
        case .doubleTrouble: return "circle.grid.2x1.fill"
        case .roleReversal: return "arrow.left.arrow.right"
        case .rollASix: return "die.face.6.fill"
        case .shadowBoxer: return "square.on.square.dashed"
        case .contrarian: return "arrow.uturn.left"
        case .pillowFight: return "bed.double.fill"
        case .stickerShock: return "doc.on.doc.fill"
        case .bigPicture: return "rectangle.landscape.rotate"
        case .origami: return "rectangle.split.1x2.fill"
        case .mixedSignals: return "arrow.triangle.swap"
        case .halfwayHome: return "flag.fill"
        case .homeSweetHome: return "house.fill"
        case .perfectionist: return "star.fill"
        case .speedrun: return "stopwatch.fill"
        case .lightningFingers: return "bolt.horizontal.fill"
        case .stubborn: return "hand.point.up.left.fill"
        case .wrongWay: return "exclamationmark.triangle.fill"
        case .neverGiveUp: return "arrow.clockwise"
        case .poke: return "hand.tap.fill"
        case .nightOwl: return "moon.stars.fill"
        }
    }

    var color: UIColor {
        let colors: [UIColor] = [
            Palette.marble, Palette.accent, Palette.star, UIColor(hex: 0x7FA7D6),
            UIColor(hex: 0xB28BD3), UIColor(hex: 0x6DB38A), UIColor(hex: 0xE58FA8),
        ]
        return colors[(Badge.allCases.firstIndex(of: self) ?? 0) % colors.count]
    }

    /// The badge for seeing through each twist.
    static func forTwist(_ twist: Twist) -> Badge? {
        switch twist {
        case .tilt: return .tiltAWhirl
        case .sleepy: return .shakeItOff
        case .breeze: return .hotAir
        case .shy: return .peekaboo
        case .snap: return .cameraShy
        case .patient: return .patience
        case .away: return .outOfSight
        case .upside: return .upsideDowner
        case .facedown: return .bellyUp
        case .charge: return .powerNap
        case .meta: return .ruleBreaker
        case .step: return .babySteps
        case .liar: return .liarLiar
        case .dark: return .lightsOut
        case .wrap: return .aroundTheWorld
        case .runaway: return .catchMe
        case .twins: return .doubleTrouble
        case .whoshome: return .roleReversal
        case .dice: return .rollASix
        case .shadow: return .shadowBoxer
        case .arrows: return .contrarian
        case .pillow: return .pillowFight
        case .peel: return .stickerShock
        case .bigscreen: return .bigPicture
        case .fold: return .origami
        default: return nil
        }
    }
}

/// Which badges are earned, a few counters, and the "Badge unlocked" toast.
@MainActor
enum Badges {
    private static let defaults = UserDefaults.standard

    static func has(_ badge: Badge) -> Bool {
        defaults.bool(forKey: "badge.\(badge.rawValue)")
    }

    nonisolated static var count: Int {
        Badge.allCases.filter { UserDefaults.standard.bool(forKey: "badge.\($0.rawValue)") }.count
    }

    static func unlock(_ badge: Badge) {
        guard !has(badge) else { return }
        defaults.set(true, forKey: "badge.\(badge.rawValue)")
        Toast.show(.badge(badge))
        // Badges pay for new looks.
        let total = count
        for skin in MarbleSkin.allCases where skin.badgesNeeded == total && total > 0 { Toast.show(.skin(skin)) }
        for theme in BoardTheme.allCases where theme.badgesNeeded == total && total > 0 { Toast.show(.theme(theme)) }
    }

    /// Bumps a saved counter and returns the new value.
    static func bump(_ key: String) -> Int {
        let value = defaults.integer(forKey: "count.\(key)") + 1
        defaults.set(value, forKey: "count.\(key)")
        return value
    }

    /// Called once a level is finished and its stars are saved.
    static func levelFinished(_ level: Level, number: Int, playTime: TimeInterval) {
        let levels = GameDirector.shared.levels
        unlock(.firstRoll)
        if !level.isPlain { unlock(.somethingsOff) }
        if let badge = Badge.forTwist(level.twist) { unlock(badge) }

        let lying: Set<Twist> = [.flip, .mirror, .reverse, .turn, .spin, .lag]
        let lyingDone = levels.indices.filter {
            lying.contains(levels[$0].twist) || levels[$0].control != .swipe
        }.allSatisfy { Progress.stars(for: $0 + 1) > 0 }
        if lyingDone { unlock(.mixedSignals) }

        let finished = levels.indices.filter { Progress.stars(for: $0 + 1) > 0 }.count
        if finished * 2 >= levels.count { unlock(.halfwayHome) }
        if finished >= levels.count { unlock(.homeSweetHome) }
        let perfect = levels.indices.filter { Progress.stars(for: $0 + 1) == 3 }.count
        if perfect >= 10 { unlock(.perfectionist) }
        if perfect >= levels.count { unlock(.speedrun) }
        if playTime < level.goldTime / 2 { unlock(.lightningFingers) }
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 4 { unlock(.nightOwl) }
    }
}

/// Unlocks appear one at a time. Keep the clock and controls clear during play.
@MainActor
enum Toast {
    enum Item {
        case badge(Badge)
        case skin(MarbleSkin)
        case theme(BoardTheme)
    }

    private static var queue: [Item] = []
    private(set) static var showing = false

    static func show(_ item: Item) {
        queue.append(item)
        guard !showing else { return }
        showing = true
        // Wait out any scene transition, so the toast lands on the scene that stays.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { MainActor.assumeIsolated { next() } }
    }

    private static func next() {
        guard !queue.isEmpty, let scene = GameDirector.shared.currentScene else {
            showing = false
            return
        }
        showing = true
        let item = queue.removeFirst()
        let top = scene.size.height - max(GameDirector.shared.safeInsets.top, 40)

        let playing = (scene as? BoardScene).map { $0.state != .won } ?? false
        let toast = SKNode()
        toast.zPosition = 5000
        let offscreen = playing ? -60 : scene.size.height + 60
        toast.position = CGPoint(x: scene.size.width / 2, y: offscreen)
        if playing { toast.setScale(0.63) }
        scene.addChild(toast)
        let width: CGFloat = playing ? 320 : min(scene.size.width - 134, 318)
        let lip = SKShapeNode(rectOf: CGSize(width: width, height: 64), cornerRadius: 32)
        lip.fillColor = UIColor(hex: 0xDCD2C3)
        lip.strokeColor = .clear
        lip.position = CGPoint(x: 0, y: -4)
        toast.addChild(lip)
        let plate = SKShapeNode(rectOf: CGSize(width: width, height: 64), cornerRadius: 32)
        plate.fillColor = Palette.tile
        plate.strokeColor = .clear
        toast.addChild(plate)
        let medal: SKNode
        let words: (caption: String, title: String)
        switch item {
        case .badge(let badge):
            medal = medalNode(badge, radius: 22, unlocked: true)
            words = ("BADGE UNLOCKED", badge.title)
        case .skin(let skin):
            medal = MarbleNode(radius: 20, skin: skin)
            words = ("NEW MARBLE", skin.name)
        case .theme(let theme):
            medal = themeSwatch(theme, size: 40)
            words = ("NEW BOARD", theme.name)
        }
        medal.position = CGPoint(x: -width / 2 + 38, y: 0)
        toast.addChild(medal)
        let caption = TextNode(words.caption, size: 11, weight: .heavy, color: Palette.faintText)
        caption.horizontalAlignmentMode = .left
        caption.position = CGPoint(x: -width / 2 + 72, y: 11)
        toast.addChild(caption)
        let name = TextNode(words.title, size: 18, weight: .heavy)
        name.horizontalAlignmentMode = .left
        name.position = CGPoint(x: -width / 2 + 72, y: -9)
        if name.frame.width > width - 86 { name.setScale((width - 86) / name.frame.width) }
        toast.addChild(name)

        Sound.shared.play(.star, volume: 0.8)
        Haptics.success()
        let destination = playing ? max(GameDirector.shared.safeInsets.bottom, 16) + 16 : top - 40
        let drop = SKAction.moveTo(y: destination, duration: 0.35)
        drop.timingMode = .easeOut
        let lift = SKAction.moveTo(y: offscreen, duration: 0.3)
        lift.timingMode = .easeIn
        medal.run(.sequence([.wait(forDuration: 0.3), .rotate(byAngle: .pi * 2, duration: 0.5)]))
        toast.run(.sequence([drop, .wait(forDuration: 2.2), lift, .removeFromParent()]))
        // A scene can disappear during this animation. Its actions then stop,
        // so the lifetime of the unlock queue cannot depend on an action finishing.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.9) { next() }
    }
}

/// A round medal: a coloured disc with a lip and a white symbol, or a grey "?" while locked.
func medalNode(_ badge: Badge, radius: CGFloat, unlocked: Bool) -> SKNode {
    let node = SKNode()
    let color = unlocked ? badge.color : UIColor(hex: 0xE2DACD)
    let lip = SKShapeNode(circleOfRadius: radius)
    lip.fillColor = unlocked ? badge.color.withBrightness(0.8) : UIColor(hex: 0xD3C9BA)
    lip.strokeColor = .clear
    lip.position = CGPoint(x: 0, y: -radius * 0.1)
    node.addChild(lip)
    let face = SKShapeNode(circleOfRadius: radius)
    face.fillColor = color
    face.strokeColor = .clear
    node.addChild(face)
    let ring = SKShapeNode(circleOfRadius: radius * 0.8)
    ring.fillColor = .clear
    ring.strokeColor = UIColor.white.withAlphaComponent(unlocked ? 0.45 : 0.6)
    ring.lineWidth = max(1.5, radius * 0.06)
    node.addChild(ring)
    let icon = symbolSprite(unlocked ? badge.symbol : "questionmark", size: radius * 0.72,
                            color: unlocked ? .white : Palette.faintText.withAlphaComponent(0.7))
    node.addChild(icon)
    return node
}

/// A little board in a theme's colours, with one block on it.
func themeSwatch(_ theme: BoardTheme, size: CGFloat) -> SKNode {
    let node = SKNode()
    if theme == .chapter {
        // Four chapters' boards in one tile.
        let side = SKShapeNode(rectOf: CGSize(width: size, height: size), cornerRadius: size * 0.24)
        side.fillColor = Palette.starEmpty
        side.strokeColor = .clear
        side.position = CGPoint(x: 0, y: -3)
        node.addChild(side)
        let crop = SKCropNode()
        let mask = SKShapeNode(rectOf: CGSize(width: size, height: size), cornerRadius: size * 0.24)
        mask.fillColor = .white
        crop.maskNode = mask
        let quarters: [(Chapter, CGFloat, CGFloat)] = [(.kitchen, -1, 1), (.garden, 1, 1), (.desk, -1, -1), (.night, 1, -1)]
        for (chapter, x, y) in quarters {
            let quarter = SKShapeNode(rectOf: CGSize(width: size / 2, height: size / 2))
            quarter.fillColor = chapter.board
            quarter.strokeColor = .clear
            quarter.position = CGPoint(x: x * size / 4, y: y * size / 4)
            crop.addChild(quarter)
            let dot = SKShapeNode(rectOf: CGSize(width: size * 0.16, height: size * 0.16), cornerRadius: size * 0.04)
            dot.fillColor = chapter.block
            dot.strokeColor = chapter.blockEdge
            dot.lineWidth = 1
            dot.position = quarter.position
            crop.addChild(dot)
        }
        node.addChild(crop)
        return node
    }
    let side = SKShapeNode(rectOf: CGSize(width: size, height: size), cornerRadius: size * 0.24)
    side.fillColor = theme.side
    side.strokeColor = .clear
    side.position = CGPoint(x: 0, y: -3)
    node.addChild(side)
    let face = SKShapeNode(rectOf: CGSize(width: size, height: size), cornerRadius: size * 0.24)
    face.fillColor = theme.board
    face.strokeColor = .clear
    node.addChild(face)
    let edge = SKShapeNode(rectOf: CGSize(width: size * 0.36, height: size * 0.36), cornerRadius: size * 0.08)
    edge.fillColor = theme.blockEdge
    edge.strokeColor = .clear
    edge.position = CGPoint(x: size * 0.14, y: size * 0.1)
    node.addChild(edge)
    let block = SKShapeNode(rectOf: CGSize(width: size * 0.36, height: size * 0.36), cornerRadius: size * 0.08)
    block.fillColor = theme.block
    block.strokeColor = .clear
    block.position = CGPoint(x: size * 0.14, y: size * 0.13)
    node.addChild(block)
    let hole = SKShapeNode(circleOfRadius: size * 0.1)
    hole.fillColor = Palette.hole
    hole.strokeColor = theme.holeRim
    hole.lineWidth = 2
    hole.position = CGPoint(x: -size * 0.18, y: -size * 0.16)
    node.addChild(hole)
    return node
}

extension UIColor {
    func withBrightness(_ factor: CGFloat) -> UIColor {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return UIColor(hue: h, saturation: s, brightness: b * factor, alpha: a)
    }
}
