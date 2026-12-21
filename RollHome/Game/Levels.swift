import Foundation

/// How a level secretly differs from a normal one. The game never says.
enum Twist: String, Decodable {
    /// A normal level: swipe, the marble slides until it hits something.
    case none

    // Swipes that lie.
    /// Up and down are swapped. Left and right still behave.
    case flip
    /// Left and right are swapped. Up and down still behave.
    case mirror
    /// Every direction is backwards.
    case reverse
    /// Every swipe is turned a quarter clockwise: swipe up, the marble goes right.
    case turn
    /// Like turn, but the controls turn a further quarter after every move.
    case spin
    /// The marble does what you asked last time. The first swipe only makes it wobble.
    case lag

    // Boards that lie.
    /// The marble moves one cell per swipe instead of sliding.
    case step
    /// The edges join up: the marble rolls off one side and in at the other.
    case wrap
    /// Some blocks are fake (the marble rolls through) and some floor has invisible walls.
    case liar
    /// The lights are out. Only the marble's glow and the hole can be seen.
    case dark
    /// The hole hops to its next spot after each of your moves.
    case runaway

    // The phone itself.
    /// Swipes only make the marble jiggle. Tilting the phone rolls it.
    case tilt
    /// The marble is asleep until the phone is shaken.
    case sleepy
    /// The board slopes down. Blowing into the mic pushes the marble uphill.
    case breeze
    /// The marble hides from fingers. Covering the top of the phone lets it roll home on its own.
    case shy
    /// The marble won't move for swipes, but it poses for a screenshot and then rolls home.
    case snap
    /// The marble rolls home by itself once you stop touching the screen for a while.
    case patient
    /// The marble only moves while nobody is watching: leave the app and come back.
    case away
    /// Swipes only work while the phone is held upside down.
    case upside
    /// Lay the phone face down and the marble rolls home in the dark.
    case facedown
    /// The marble is out of battery: plug the phone in (or hold a finger down to charge it).
    case charge
    /// The restart button doesn't restart. It sends the marble home.
    case meta

    /// Levels you solve by swiping on the grid, where par counts.
    var countsMoves: Bool {
        switch self {
        case .none, .flip, .mirror, .reverse, .turn, .spin, .lag, .step, .wrap, .liar, .dark, .runaway, .sleepy, .upside:
            return true
        default:
            return false
        }
    }
}

struct Cell: Hashable {
    let c: Int
    let r: Int
}

/// Row 0 is the top row, so "up" lowers `r`.
enum Direction: CaseIterable {
    case right, left, up, down

    var step: (dc: Int, dr: Int) {
        switch self {
        case .right: return (1, 0)
        case .left: return (-1, 0)
        case .up: return (0, -1)
        case .down: return (0, 1)
        }
    }

    var opposite: Direction {
        switch self {
        case .right: return .left
        case .left: return .right
        case .up: return .down
        case .down: return .up
        }
    }

    /// A quarter turn clockwise: up becomes right.
    var clockwise: Direction {
        switch self {
        case .up: return .right
        case .right: return .down
        case .down: return .left
        case .left: return .up
        }
    }
}

private struct LevelFile: Decodable {
    struct Spec: Decodable {
        let twist: Twist
        let rows: [String]
    }

    let levels: [Spec]
}

/// A board parsed from `levels.json`:
/// `.` floor, `#` block, `o` marble, `H` hole,
/// `g` ghost block (drawn as a block, rolled through), `x` invisible wall (drawn as floor, stops the marble),
/// `2` `3` ... where a runaway hole hops next.
///
/// The rules must match tools/level_lab.py, which checks every level and sets its par.
struct Level {
    let twist: Twist
    let cols: Int
    let rows: Int
    /// Everything drawn as a block, real or not.
    let blocks: Set<Cell>
    /// Everything that stops the marble, seen or not.
    let solid: Set<Cell>
    let ghosts: Set<Cell>
    let invisibleWalls: Set<Cell>
    let start: Cell
    /// The hole's spots. Only runaway levels have more than one.
    let holes: [Cell]
    var hole: Cell { holes[0] }
    /// Fewest swipes that solve the level, worked out by search.
    private(set) var par = 0

    init?(twist: Twist, rows lines: [String]) {
        guard let width = lines.first?.count, width > 0 else { return nil }
        var blocks = Set<Cell>(), solid = Set<Cell>(), ghosts = Set<Cell>(), walls = Set<Cell>()
        var start: Cell?
        var holeSpots: [Int: Cell] = [:]
        for (r, line) in lines.enumerated() {
            for (c, character) in line.enumerated() {
                let cell = Cell(c: c, r: r)
                switch character {
                case "#": blocks.insert(cell); solid.insert(cell)
                case "g": blocks.insert(cell); ghosts.insert(cell)
                case "x": solid.insert(cell); walls.insert(cell)
                case "o": start = cell
                case "H": holeSpots[1] = cell
                default:
                    if let n = character.wholeNumberValue { holeSpots[n] = cell }
                }
            }
        }
        guard let start, holeSpots[1] != nil else { return nil }
        self.twist = twist
        cols = width
        rows = lines.count
        self.blocks = blocks
        self.solid = solid
        self.ghosts = ghosts
        invisibleWalls = walls
        self.start = start
        holes = holeSpots.keys.sorted().compactMap { holeSpots[$0] }
        par = solution(from: start, holeIndex: 0)?.count ?? 0
    }

    func inBounds(_ cell: Cell) -> Bool {
        cell.c >= 0 && cell.c < cols && cell.r >= 0 && cell.r < rows
    }

    func isOpen(_ cell: Cell) -> Bool {
        inBounds(cell) && !solid.contains(cell)
    }

    /// The marble slides until the next cell is solid or the edge (wrap levels go round;
    /// step levels move one cell). Rolling over the hole drops it in.
    func slide(from cell: Cell, _ direction: Direction, holeIndex: Int = 0) -> (end: Cell, intoHole: Bool) {
        let target = holes[holeIndex]
        var current = cell
        while true {
            var next = Cell(c: current.c + direction.step.dc, r: current.r + direction.step.dr)
            if twist == .wrap {
                next = Cell(c: (next.c + cols) % cols, r: (next.r + rows) % rows)
                if next == cell { return (cell, false) }
            } else if !inBounds(next) {
                return (current, false)
            }
            if solid.contains(next) { return (current, false) }
            current = next
            if current == target { return (current, true) }
            if twist == .step { return (current, false) }
        }
    }

    /// Where the hole is after a move that didn't end in it, and whether it landed on the marble.
    func holeAfterMove(marble: Cell, holeIndex: Int) -> (index: Int, caught: Bool) {
        guard twist == .runaway, holes.count > 1 else { return (holeIndex, false) }
        let next = (holeIndex + 1) % holes.count
        return (next, holes[next] == marble)
    }

    /// Shortest list of swipes from a cell into the hole, or nil if there is none.
    func solution(from cell: Cell, holeIndex: Int = 0) -> [Direction]? {
        struct State: Hashable { let cell: Cell; let hole: Int }
        let first = State(cell: cell, hole: holeIndex)
        var queue: [(State, [Direction])] = [(first, [])]
        var seen: Set<State> = [first]
        var index = 0
        while index < queue.count {
            let (state, path) = queue[index]
            index += 1
            for direction in [Direction.right, .left, .up, .down] {
                let result = slide(from: state.cell, direction, holeIndex: state.hole)
                if result.intoHole { return path + [direction] }
                guard result.end != state.cell else { continue }
                let after = holeAfterMove(marble: result.end, holeIndex: state.hole)
                if after.caught { return path + [direction] }
                let next = State(cell: result.end, hole: after.index)
                if !seen.contains(next) {
                    seen.insert(next)
                    queue.append((next, path + [direction]))
                }
            }
        }
        return nil
    }

    /// The move count for three stars.
    var movePar: Int { twist == .lag ? par + 1 : par }

    /// Seconds to finish within for three stars. Tight on purpose: a twist level only
    /// gets three stars from someone who sees through it fast.
    var goldTime: TimeInterval {
        switch twist {
        case .none: return 3 + Double(par) * 1.1
        case .tilt: return 12
        case .breeze: return 15
        case .shy, .snap, .away, .facedown: return 10
        case .patient: return 14
        case .charge: return 16
        case .meta: return 8
        case .sleepy: return 6 + Double(par) * 1.2
        case .upside: return 9 + Double(par) * 1.5
        default: return 5 + Double(par) * 1.3
        }
    }

    /// Three stars needs both the move par and the gold time. Levels without
    /// moves to count go by time alone.
    func stars(moves: Int, seconds: TimeInterval) -> Int {
        if twist.countsMoves {
            if moves <= movePar, seconds <= goldTime { return 3 }
            if moves <= movePar + 2, seconds <= goldTime * 2 { return 2 }
            return 1
        }
        if seconds <= goldTime { return 3 }
        if seconds <= goldTime * 2.5 { return 2 }
        return 1
    }

    static func loadAll() -> [Level] {
        guard let url = Bundle.main.url(forResource: "levels", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(LevelFile.self, from: data) else { return [] }
        return file.levels.compactMap { Level(twist: $0.twist, rows: $0.rows) }
    }
}

/// Best stars and unlocked levels, saved on the device. Level numbers start at 1.
enum Progress {
    static var unlocked: Int {
        max(1, UserDefaults.standard.integer(forKey: "unlocked"))
    }

    static func stars(for number: Int) -> Int {
        UserDefaults.standard.integer(forKey: "stars.\(number)")
    }

    static func record(number: Int, stars: Int) {
        let defaults = UserDefaults.standard
        if stars > self.stars(for: number) { defaults.set(stars, forKey: "stars.\(number)") }
        if number + 1 > unlocked { defaults.set(number + 1, forKey: "unlocked") }
    }
}
