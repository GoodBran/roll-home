import SpriteKit

// How a board looks: its shaped tray, walls that join up, and each chapter's own
// floor, blocks and hole. Nothing here changes how a level plays.

/// The outline of some rectangles merged into one shape, with every corner rounded:
/// outer corners by `convex`, inner ones by `concave`. Rectangles that touch or overlap merge.
func roundedOutline(of rects: [CGRect], convex: CGFloat, concave: CGFloat) -> CGPath {
    guard var union = rects.first.map({ CGPath(rect: $0, transform: nil) }) else { return CGMutablePath() }
    for rect in rects.dropFirst() {
        union = union.union(CGPath(rect: rect, transform: nil))
    }
    var loops: [[CGPoint]] = []
    var current: [CGPoint] = []
    union.applyWithBlock { pointer in
        let element = pointer.pointee
        switch element.type {
        case .moveToPoint:
            if current.count > 2 { loops.append(current) }
            current = [element.points[0]]
        case .addLineToPoint:
            current.append(element.points[0])
        case .addQuadCurveToPoint:
            current.append(element.points[1])
        case .addCurveToPoint:
            current.append(element.points[2])
        case .closeSubpath:
            if current.count > 2 { loops.append(current) }
            current = []
        @unknown default:
            break
        }
    }
    if current.count > 2 { loops.append(current) }

    let path = CGMutablePath()
    for loop in loops {
        let points = cornersOnly(loop)
        let n = points.count
        guard n >= 3 else { continue }
        // Which way the loop runs, so outer and inner corners can be told apart.
        var area: CGFloat = 0
        for i in 0..<n {
            let a = points[i], b = points[(i + 1) % n]
            area += a.x * b.y - b.x * a.y
        }
        let first = points[n - 1], second = points[0]
        path.move(to: CGPoint(x: (first.x + second.x) / 2, y: (first.y + second.y) / 2))
        for i in 0..<n {
            let previous = points[(i + n - 1) % n], corner = points[i], next = points[(i + 1) % n]
            let turn = (corner.x - previous.x) * (next.y - corner.y) - (corner.y - previous.y) * (next.x - corner.x)
            let isOuter = (turn > 0) == (area > 0)
            let room = min(hypot(corner.x - previous.x, corner.y - previous.y), hypot(next.x - corner.x, next.y - corner.y)) / 2
            path.addArc(tangent1End: corner, tangent2End: next, radius: max(0, min(isOuter ? convex : concave, room)))
        }
        path.closeSubpath()
    }
    return path
}

/// A loop's points with repeats and points along a straight edge taken out.
private func cornersOnly(_ raw: [CGPoint]) -> [CGPoint] {
    var points: [CGPoint] = []
    for point in raw where points.last.map({ hypot($0.x - point.x, $0.y - point.y) > 0.01 }) ?? true {
        points.append(point)
    }
    if let first = points.first, let last = points.last, points.count > 1, hypot(first.x - last.x, first.y - last.y) < 0.01 {
        points.removeLast()
    }
    var changed = true
    while changed, points.count > 3 {
        changed = false
        for i in points.indices {
            let a = points[(i + points.count - 1) % points.count], b = points[i], c = points[(i + 1) % points.count]
            let cross = (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x)
            if abs(cross) < 0.01 {
                points.remove(at: i)
                changed = true
                break
            }
        }
    }
    return points
}

/// A small, steady random number for a cell, so decorations don't jump between visits.
private func jitter(_ cell: Cell, _ salt: Int) -> CGFloat {
    var x = UInt32(truncatingIfNeeded: cell.c &* 73_856_093 ^ cell.r &* 19_349_663 ^ salt &* 83_492_791)
    x ^= x >> 13
    x = x &* 0x5BD1_E995
    x ^= x >> 15
    return CGFloat(x % 10_000) / 10_000
}

extension BoardScene {
    var chapter: Chapter { Chapter.of(index: index) }

    /// Text over the backdrop: light in the night sky and over a dark level's darkness.
    var titleInk: UIColor { level.trick == .title ? Palette.text : level.twist == .dark ? Chapter.night.ink : chapter.ink }
    var statusInk: UIColor { level.trick == .title ? Palette.faintText : level.twist == .dark ? Chapter.night.faintInk : chapter.faintInk }
}

/// The playable board and the home screen miniature share one drawing of each chapter.
struct BoardArt {
    let level: Level
    let chapter: Chapter
    let gridRect: CGRect
    var cellSize: CGSize {
        CGSize(width: gridRect.width / CGFloat(level.cols), height: gridRect.height / CGFloat(level.rows))
    }
    var cell: CGFloat { min(cellSize.width, cellSize.height) }

    /// Board-layer position of the centre of a board cell. Works for cells just off the board too.
    func point(_ cell: Cell) -> CGPoint {
        CGPoint(
            x: gridRect.minX + (CGFloat(cell.c) + 0.5) * cellSize.width,
            y: gridRect.maxY - (CGFloat(cell.r) + 0.5) * cellSize.height
        )
    }

    /// Whether the board takes the chapter's colours (the default board theme) rather than a chosen one.
    var chapterColors: Bool { BoardTheme.current == .chapter }

    /// The full square of a board cell, in board-layer coordinates.
    func cellRect(_ cell: Cell) -> CGRect {
        let center = point(cell)
        return CGRect(x: center.x - cellSize.width / 2, y: center.y - cellSize.height / 2, width: cellSize.width, height: cellSize.height)
    }

    /// The tray, following the board's shape: a thick side, a face and a lit edge.
    func shapedSurface(margin: CGFloat) -> SKNode {
        var cells: [Cell] = []
        for r in 0..<level.rows {
            for c in 0..<level.cols where level.inBounds(Cell(c: c, r: r)) {
                if level.trick == .escape, level.onRim(Cell(c: c, r: r)) { continue }
                cells.append(Cell(c: c, r: r))
            }
        }
        func outline(_ grow: CGFloat, _ radius: CGFloat) -> CGPath {
            roundedOutline(of: cells.map { cellRect($0).insetBy(dx: -grow, dy: -grow) }, convex: radius, concave: radius * 0.45)
        }
        let node = SKNode()
        let face = outline(margin, 24)
        var down = CGAffineTransform(translationX: 0, y: -6)
        let side = SKShapeNode(path: face.copy(using: &down) ?? face)
        side.fillColor = Palette.boardSide
        side.strokeColor = .clear
        node.addChild(side)
        let top = SKShapeNode(path: face)
        top.fillColor = Palette.board
        top.strokeColor = .clear
        node.addChild(top)
        let lit = SKShapeNode(path: outline(margin - 1.5, 22.5))
        lit.fillColor = .clear
        lit.strokeColor = UIColor.white.withAlphaComponent(chapterColors && chapter.isDark ? 0.14 : 0.5)
        lit.lineWidth = 2
        node.addChild(lit)
        return node
    }

    // MARK: Walls

    /// Blocks that touch join into one wall. Returns the walls, each with its cells, in drop order.
    func buildWalls(_ cells: Set<Cell>) -> [(node: SKNode, cells: [Cell])] {
        var left = cells
        var walls: [(SKNode, [Cell])] = []
        for start in cells.sorted(by: { ($0.r, $0.c) < ($1.r, $1.c) }) where left.contains(start) {
            var group: [Cell] = []
            var todo = [start]
            left.remove(start)
            while let cell = todo.popLast() {
                group.append(cell)
                for (dc, dr) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                    let next = Cell(c: cell.c + dc, r: cell.r + dr)
                    if left.remove(next) != nil { todo.append(next) }
                }
            }
            walls.append((wallNode(group), group))
        }
        return walls
    }

    private func wallNode(_ group: [Cell]) -> SKNode {
        let members = Set(group)
        let inset = cell * 0.05
        let bounds = group.map(cellRect).reduce(CGRect.null) { $0.union($1) }
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        func local(_ rect: CGRect) -> CGRect { rect.offsetBy(dx: -center.x, dy: -center.y) }

        var rects: [CGRect] = []
        for spot in group {
            let square = local(cellRect(spot)).insetBy(dx: inset, dy: inset)
            rects.append(square)
            // Bridges to the right and below, so neighbours merge without a seam.
            if members.contains(Cell(c: spot.c + 1, r: spot.r)) {
                rects.append(CGRect(x: square.midX, y: square.minY, width: cellSize.width, height: square.height))
            }
            if members.contains(Cell(c: spot.c, r: spot.r + 1)) {
                rects.append(CGRect(x: square.minX, y: square.midY - cellSize.height, width: square.width, height: cellSize.height))
            }
            // Where four blocks meet, the bridges leave a pinhole in the middle: fill it.
            if members.contains(Cell(c: spot.c + 1, r: spot.r)), members.contains(Cell(c: spot.c, r: spot.r + 1)),
               members.contains(Cell(c: spot.c + 1, r: spot.r + 1)) {
                rects.append(CGRect(x: square.midX, y: square.midY - cellSize.height, width: cellSize.width, height: cellSize.height))
            }
        }
        let radius = cell * 0.2
        let shape = roundedOutline(of: rects, convex: radius, concave: radius * 0.5)
        let node = SKNode()
        node.position = center
        node.zPosition = 5
        var down = CGAffineTransform(translationX: 0, y: -4)
        let edge = SKShapeNode(path: shape.copy(using: &down) ?? shape)
        edge.fillColor = Palette.blockEdge
        edge.strokeColor = .clear
        node.addChild(edge)
        let face = SKShapeNode(path: shape)
        face.fillColor = Palette.block
        face.strokeColor = Palette.blockEdge.withAlphaComponent(chapter == .kitchen ? 0.85 : 0.4)
        face.lineWidth = 1.3
        node.addChild(face)

        // A soft shine along each run of top edges.
        let height = cellSize.height - 2 * inset
        let topEdge = group.filter { !members.contains(Cell(c: $0.c, r: $0.r - 1)) }.sorted { ($0.r, $0.c) < ($1.r, $1.c) }
        var runs: [[Cell]] = []
        for spot in topEdge {
            if let last = runs.last?.last, last.r == spot.r, last.c + 1 == spot.c {
                runs[runs.count - 1].append(spot)
            } else {
                runs.append([spot])
            }
        }
        for run in runs {
            guard let first = run.first, let last = run.last else { continue }
            let a = local(cellRect(first)).insetBy(dx: inset, dy: inset), b = local(cellRect(last)).insetBy(dx: inset, dy: inset)
            let shine = SKShapeNode(
                rect: CGRect(x: a.minX + radius * 0.6, y: a.maxY - height * 0.26, width: b.maxX - a.minX - radius * 1.2, height: height * 0.16),
                cornerRadius: height * 0.08
            )
            shine.fillColor = UIColor.white.withAlphaComponent(chapter == .kitchen && chapterColors ? 0.7 : 0.22)
            shine.strokeColor = .clear
            node.addChild(shine)
        }
        for spot in group {
            decorateBlock(spot, in: node, square: local(cellRect(spot)).insetBy(dx: inset, dy: inset), topEdge: !members.contains(Cell(c: spot.c, r: spot.r - 1)), members: members)
        }
        return node
    }

    /// The chapter's touch on a block: sugar crystals, hedge leaves, an eraser's sleeve, soap bubbles, craters.
    private func decorateBlock(_ spot: Cell, in node: SKNode, square: CGRect, topEdge: Bool, members: Set<Cell>) {
        let size = square.width
        func random(_ salt: Int) -> CGFloat { jitter(spot, salt) }
        switch chapter {
        case .kitchen:
            for k in 0..<3 {
                let grain = SKShapeNode(rectOf: CGSize(width: size * 0.05, height: size * 0.05))
                grain.fillColor = Palette.blockEdge.withAlphaComponent(0.55)
                grain.strokeColor = .clear
                grain.zRotation = .pi / 4
                grain.position = CGPoint(x: square.minX + size * (0.25 + random(k) * 0.5), y: square.minY + size * (0.18 + random(k + 9) * 0.45))
                node.addChild(grain)
            }
        case .garden:
            if topEdge {
                // Leafy bumps along the top of the hedge.
                for k in 0..<3 {
                    let leaf = SKShapeNode(circleOfRadius: size * 0.14)
                    leaf.fillColor = Palette.block
                    leaf.strokeColor = .clear
                    leaf.position = CGPoint(x: square.minX + size * (0.2 + 0.3 * CGFloat(k)), y: square.maxY - size * 0.04)
                    node.insertChild(leaf, at: 1)
                }
            }
            for k in 0..<3 {
                let dot = SKShapeNode(ellipseOf: CGSize(width: size * 0.12, height: size * 0.08))
                dot.fillColor = UIColor.white.withAlphaComponent(0.16)
                dot.strokeColor = .clear
                dot.zRotation = random(k + 3) * .pi
                dot.position = CGPoint(x: square.minX + size * (0.2 + random(k) * 0.6), y: square.minY + size * (0.15 + random(k + 5) * 0.45))
                node.addChild(dot)
            }
        case .desk:
            // The paper sleeve round an eraser, running on across joined blocks.
            let joinsLeft = members.contains(Cell(c: spot.c - 1, r: spot.r))
            let joinsRight = members.contains(Cell(c: spot.c + 1, r: spot.r))
            let x0 = joinsLeft ? square.minX - cellSize.width * 0.06 : square.minX
            let x1 = joinsRight ? square.maxX + cellSize.width * 0.06 : square.maxX
            let sleeve = SKShapeNode(rect: CGRect(x: x0, y: square.minY + size * 0.3, width: x1 - x0, height: size * 0.3))
            sleeve.fillColor = chapterColors ? UIColor(hex: 0x8DB3E2) : Palette.blockEdge.withAlphaComponent(0.5)
            sleeve.strokeColor = .clear
            node.addChild(sleeve)
        case .bath:
            for k in 0..<2 {
                let bubble = SKShapeNode(circleOfRadius: size * (0.05 + random(k) * 0.05))
                bubble.fillColor = UIColor.white.withAlphaComponent(0.25)
                bubble.strokeColor = UIColor.white.withAlphaComponent(0.8)
                bubble.lineWidth = 1.2
                bubble.position = CGPoint(x: square.minX + size * (0.22 + random(k + 2) * 0.56), y: square.minY + size * (0.18 + random(k + 4) * 0.4))
                node.addChild(bubble)
            }
        case .night, .trust:
            for k in 0..<2 {
                let crater = SKShapeNode(circleOfRadius: size * (0.06 + random(k) * 0.06))
                crater.fillColor = Palette.blockEdge.withAlphaComponent(0.75)
                crater.strokeColor = .clear
                crater.position = CGPoint(x: square.minX + size * (0.22 + random(k + 2) * 0.56), y: square.minY + size * (0.16 + random(k + 4) * 0.42))
                node.addChild(crater)
            }
        case .backstage:
            // Velvet folds.
            for k in 0..<3 {
                let fold = SKShapeNode(rectOf: CGSize(width: size * 0.07, height: size * 0.5), cornerRadius: size * 0.035)
                fold.fillColor = Palette.blockEdge.withAlphaComponent(0.55)
                fold.strokeColor = .clear
                fold.position = CGPoint(x: square.minX + size * (0.24 + 0.26 * CGFloat(k)), y: square.minY + size * 0.36)
                node.addChild(fold)
            }
        }
    }

    // MARK: Floor

    /// A faint mark for an open cell: a tile, a tuft of grass, a ruled line, a star, or a dot.
    func floorMark(_ spot: Cell) -> SKNode {
        let rect = cellRect(spot)
        let color = chapterColors ? chapter.floorMark : Palette.blockEdge.withAlphaComponent(0.4)
        let dotRadius = max(2, cell * 0.035)
        func dot() -> SKShapeNode {
            let dot = SKShapeNode(circleOfRadius: dotRadius)
            dot.fillColor = color
            dot.strokeColor = .clear
            dot.position = CGPoint(x: rect.midX, y: rect.midY)
            return dot
        }
        switch chapter {
        case .kitchen, .bath:
            let tile = SKShapeNode(rect: rect.insetBy(dx: 1.5, dy: 1.5), cornerRadius: chapter == .bath ? cell * 0.12 : 3)
            tile.fillColor = .clear
            tile.strokeColor = color
            tile.lineWidth = 1.2
            return tile
        case .garden:
            guard jitter(spot, 1) < 0.4 else { return dot() }
            let tuft = CGMutablePath()
            let base = CGPoint(x: rect.midX + (jitter(spot, 2) - 0.5) * cell * 0.3, y: rect.midY - cell * 0.08)
            for k in -1...1 {
                tuft.move(to: base)
                tuft.addLine(to: CGPoint(x: base.x + CGFloat(k) * cell * 0.07, y: base.y + cell * (k == 0 ? 0.17 : 0.12)))
            }
            let node = SKShapeNode(path: tuft)
            node.strokeColor = color
            node.lineWidth = 2
            node.lineCap = .round
            return node
        case .desk:
            let node = SKNode()
            let line = SKShapeNode(rect: CGRect(x: rect.minX, y: rect.minY + 1, width: rect.width, height: 1.2))
            line.fillColor = color
            line.strokeColor = .clear
            node.addChild(line)
            node.addChild(dot())
            return node
        case .night, .trust:
            guard jitter(spot, 1) < 0.35 else { return dot() }
            let star = starNode(radius: cell * 0.07, filled: true)
            star.fillColor = color
            star.position = CGPoint(x: rect.midX, y: rect.midY)
            return star
        case .backstage:
            // Floorboards, with a joint here and there.
            let planks = CGMutablePath()
            for y in [rect.minY, rect.midY] {
                planks.move(to: CGPoint(x: rect.minX, y: y))
                planks.addLine(to: CGPoint(x: rect.maxX, y: y))
            }
            let joint = rect.minX + rect.width * (0.2 + jitter(spot, 3) * 0.6)
            let base = jitter(spot, 4) < 0.5 ? rect.minY : rect.midY
            planks.move(to: CGPoint(x: joint, y: base))
            planks.addLine(to: CGPoint(x: joint, y: base + rect.height / 2))
            let node = SKShapeNode(path: planks)
            node.strokeColor = color
            node.lineWidth = 1.2
            return node
        }
    }

    // MARK: Hole

    /// A hole: rim, pit and a slow ripple.
    func holeLook(dark: Bool) -> SKNode {
        let node = SKNode()
        let ring = SKShapeNode(circleOfRadius: cell * 0.41)
        ring.strokeColor = dark ? Palette.star : Palette.holeRim
        ring.fillColor = .clear
        ring.lineWidth = 3
        node.addChild(ring)
        // A slow ripple, so the goal catches the eye without shouting.
        ring.run(.repeatForever(.sequence([
            .group([.scale(to: 1.45, duration: 1.4), .fadeOut(withDuration: 1.4)]),
            .scale(to: 1, duration: 0), .fadeIn(withDuration: 0), .wait(forDuration: 0.9),
        ])))
        let rim = SKShapeNode(circleOfRadius: cell * 0.41)
        rim.fillColor = Palette.holeRim
        rim.strokeColor = .clear
        node.addChild(rim)
        let hole = SKShapeNode(circleOfRadius: cell * 0.35)
        hole.fillColor = Palette.hole
        hole.strokeColor = .clear
        node.addChild(hole)
        let depth = SKShapeNode(circleOfRadius: cell * 0.27)
        depth.fillColor = UIColor(hex: 0x29231F)
        depth.strokeColor = .clear
        depth.position = CGPoint(x: 0, y: -cell * 0.05)
        node.addChild(depth)
        if !dark, let trim = holeTrim() { node.addChild(trim) }
        return node
    }

    /// The chapter's trim round the hole: a drain grate, grass, a plughole's shine, a swirl.
    func holeTrim() -> SKNode? {
        switch chapter {
        case .kitchen:
            let grate = CGMutablePath()
            let span = cell * 0.24
            for offset in [-span * 0.5, 0, span * 0.5] {
                grate.move(to: CGPoint(x: -span, y: offset))
                grate.addLine(to: CGPoint(x: span, y: offset))
            }
            let node = SKShapeNode(path: grate)
            node.strokeColor = Palette.holeRim.withAlphaComponent(0.9)
            node.lineWidth = 2
            node.lineCap = .round
            return node
        case .garden:
            let node = SKNode()
            for k in 0..<3 {
                let angle = CGFloat(k) * 0.9 + 2.2
                let tuft = CGMutablePath()
                let base = CGPoint(x: cos(angle) * cell * 0.4, y: sin(angle) * cell * 0.4)
                for lean in [-1.0, 0, 1.0] as [CGFloat] {
                    tuft.move(to: base)
                    tuft.addLine(to: CGPoint(x: base.x + lean * cell * 0.06, y: base.y + cell * 0.13))
                }
                let blades = SKShapeNode(path: tuft)
                blades.strokeColor = UIColor(hex: 0x5E8F42)
                blades.lineWidth = 2
                blades.lineCap = .round
                node.addChild(blades)
            }
            return node
        case .bath:
            let shine = SKShapeNode(circleOfRadius: cell * 0.3)
            shine.fillColor = .clear
            shine.strokeColor = UIColor.white.withAlphaComponent(0.4)
            shine.lineWidth = 1.5
            return shine
        case .night, .trust:
            let swirl = CGMutablePath()
            swirl.addArc(center: .zero, radius: cell * 0.2, startAngle: 0, endAngle: .pi * 1.3, clockwise: false)
            let node = SKShapeNode(path: swirl)
            node.strokeColor = chapter.holeRim.withAlphaComponent(0.7)
            node.lineWidth = 2
            node.lineCap = .round
            node.run(.repeatForever(.rotate(byAngle: -.pi * 2, duration: 6)))
            return node
        case .desk, .backstage:
            return nil
        }
    }
}
