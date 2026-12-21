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
    /// Two marbles. The sleeping one moves; after each move they swap who is asleep.
    case twins
    /// The hole has the eyes. Swipes move the hole, and the still red marble is the goal.
    case whoshome
    /// A die instead of a marble: it tumbles one cell per swipe and drops in only on a six.
    case dice
    /// The light comes from the wrong side. Blocks are drawn up and left of where they stand;
    /// their shadows are the real thing.
    case shadow
    /// Friendly floor arrows that push the marble the opposite way.
    case arrows
    /// Pillows bounce the marble back the way it came.
    case pillow
    /// The board is a sticker with a painted hole. Peel the curled corner to find the real one.
    case peel
    /// The board is wider than the screen. Turn the phone sideways to see the rest.
    case bigscreen
    /// Pinch the board to fold it in half, bringing the hole across to the marble's side.
    case fold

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
        case .none, .flip, .mirror, .reverse, .turn, .spin, .lag, .step, .wrap, .liar, .dark, .runaway, .sleepy, .upside,
             .twins, .whoshome, .dice, .shadow, .arrows, .pillow, .peel, .bigscreen, .fold:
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

/// A die as the faces on top, toward the top of the screen and toward the right.
/// Opposite faces add up to seven.
struct Die: Hashable {
    var top = 1, north = 2, east = 3

    func rolled(_ direction: Direction) -> Die {
        switch direction {
        case .up: return Die(top: 7 - north, north: top, east: east)
        case .down: return Die(top: north, north: 7 - top, east: east)
        case .right: return Die(top: 7 - east, north: north, east: top)
        case .left: return Die(top: east, north: north, east: 7 - top)
        }
    }
}

/// Everything about a board that can change while playing.
struct PlayState: Hashable {
    /// The marble the next swipe moves (on twins levels, the sleeping one).
    var marble: Cell
    /// The other marble on twins levels.
    var twin: Cell?
    /// Which of the runaway hole's spots it is on.
    var hole = 0
    var die: Die?
    /// Fold levels: 0 unfolded, 1 the bottom half kept, 2 the top half kept.
    var fold = 0
    /// Peel levels: whether the sticker has come off.
    var peeled = false
}

/// Something the player does: a swipe, or one of the free gestures.
enum Action: Hashable {
    case swipe(Direction)
    case fold
    case peel

    var direction: Direction? {
        if case .swipe(let direction) = self { return direction }
        return nil
    }
}

/// What one swipe does.
struct MoveResult {
    var state: PlayState
    /// The cells rolled through in order, after the start. Bounces and arrow turns are in it.
    var route: [Cell]
    /// It rolled into the hole.
    var rolledIn = false
    /// The runaway hole hopped onto it.
    var caught = false
}

/// A board parsed from `levels.json`:
/// `.` floor, `#` block, `o` marble, `H` hole,
/// `g` ghost block (drawn as a block, rolled through), `x` invisible wall (drawn as floor, stops the marble),
/// `2` `3` ... where a runaway hole hops next, `O` the second marble on twins levels,
/// `p` pillow, `<` `>` `^` `v` floor arrows (they push the other way), `h` a painted hole,
/// `_` not part of the board (shaped boards leave cells out; the marble stops at their edge).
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
    let pillows: Set<Cell>
    /// Cells left out of a shaped board.
    let void: Set<Cell>
    /// Floor arrows, by the way they point. They push the marble the opposite way.
    let arrows: [Cell: Direction]
    let start: Cell
    let twinStart: Cell?
    /// The hole painted on a peel level's sticker.
    let paintedHole: Cell?
    /// The hole's spots. Only runaway levels have more than one.
    let holes: [Cell]
    var hole: Cell { holes[0] }
    /// Fewest swipes that solve the level, worked out by search.
    private(set) var par = 0

    init?(twist: Twist, rows lines: [String]) {
        guard let width = lines.first?.count, width > 0 else { return nil }
        var blocks = Set<Cell>(), solid = Set<Cell>(), ghosts = Set<Cell>(), walls = Set<Cell>(), pillows = Set<Cell>()
        var void = Set<Cell>()
        var arrows: [Cell: Direction] = [:]
        var start: Cell?, twin: Cell?, painted: Cell?
        var holeSpots: [Int: Cell] = [:]
        for (r, line) in lines.enumerated() {
            for (c, character) in line.enumerated() {
                let cell = Cell(c: c, r: r)
                switch character {
                case "#": blocks.insert(cell); solid.insert(cell)
                case "g": blocks.insert(cell); ghosts.insert(cell)
                case "x": solid.insert(cell); walls.insert(cell)
                case "p": pillows.insert(cell)
                case "_": void.insert(cell)
                case ">": arrows[cell] = .right
                case "<": arrows[cell] = .left
                case "^": arrows[cell] = .up
                case "v": arrows[cell] = .down
                case "o": start = cell
                case "O": twin = cell
                case "h": painted = cell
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
        self.pillows = pillows
        self.void = void
        self.arrows = arrows
        self.start = start
        twinStart = twist == .twins ? twin : nil
        paintedHole = painted
        holes = holeSpots.keys.sorted().compactMap { holeSpots[$0] }
        par = solution(from: initialState)?.filter { $0.direction != nil }.count ?? 0
    }

    var initialState: PlayState {
        PlayState(marble: start, twin: twinStart, die: twist == .dice ? Die() : nil)
    }

    /// On the board: inside the grid and not one of a shaped board's missing cells.
    func inBounds(_ cell: Cell) -> Bool {
        cell.c >= 0 && cell.c < cols && cell.r >= 0 && cell.r < rows && !void.contains(cell)
    }

    /// On the board, and on the kept half once a fold level is folded.
    func inBounds(_ cell: Cell, _ state: PlayState) -> Bool {
        guard inBounds(cell) else { return false }
        switch state.fold {
        case 1: return cell.r >= rows / 2
        case 2: return cell.r < rows / 2
        default: return true
        }
    }

    func isOpen(_ cell: Cell) -> Bool {
        inBounds(cell) && !solid.contains(cell)
    }

    /// The cell a fold carries a cell to: mirrored across the middle row.
    func mirror(_ cell: Cell) -> Cell {
        Cell(c: cell.c, r: rows - 1 - cell.r)
    }

    /// Whether a cell holds one of `cells`, counting the folded-over flap.
    private func has(_ cells: Set<Cell>, _ cell: Cell, _ state: PlayState) -> Bool {
        cells.contains(cell) || (state.fold != 0 && cells.contains(mirror(cell)))
    }

    /// Where the hole is now, or nil while a peel level's sticker hides it.
    func holeCell(_ state: PlayState) -> Cell? {
        if twist == .peel, !state.peeled { return nil }
        let spot = holes[state.hole]
        if state.fold != 0, !inBounds(spot, state) { return mirror(spot) }
        return spot
    }

    /// One swipe. The marble slides until the next cell is solid or the edge (wrap levels go
    /// round; step and dice levels move one cell). Pillows bounce it back once, floor arrows
    /// turn it the opposite way, and rolling over the hole drops it in. Nil if it can't move.
    func move(_ state: PlayState, _ swipe: Direction) -> MoveResult? {
        let hole = holeCell(state)
        var direction = swipe
        var current = state.marble
        var die = state.die
        var route: [Cell] = []
        var bounced = false
        var seen = Set<[Int]>()
        func finish(rolledIn: Bool) -> MoveResult {
            var next = state
            next.die = die
            if rolledIn {
                next.marble = current
                return MoveResult(state: next, route: route, rolledIn: true)
            }
            var caught = false
            if twist == .runaway, holes.count > 1 {
                next.hole = (state.hole + 1) % holes.count
                caught = holes[next.hole] == current
            }
            if twist == .twins, let twin = state.twin {
                next.marble = twin
                next.twin = current
            } else {
                next.marble = current
            }
            return MoveResult(state: next, route: route, caught: caught)
        }
        while seen.insert([current.c, current.r, Direction.allCases.firstIndex(of: direction) ?? 0]).inserted {
            var next = Cell(c: current.c + direction.step.dc, r: current.r + direction.step.dr)
            if twist == .wrap {
                next = Cell(c: (next.c + cols) % cols, r: (next.r + rows) % rows)
                if next == state.marble { return nil }
            } else if !inBounds(next, state) {
                break
            }
            if has(pillows, next, state) {
                if bounced { break }
                bounced = true
                direction = direction.opposite
                continue
            }
            if has(solid, next, state) || next == state.twin { break }
            current = next
            route.append(current)
            die = die?.rolled(direction)
            if current == hole, die == nil || die?.top == 6 { return finish(rolledIn: true) }
            if state.fold == 0, let arrow = arrows[current] { direction = arrow.opposite }
            if twist == .step || twist == .dice { break }
        }
        return route.isEmpty ? nil : finish(rolledIn: false)
    }

    /// Folds the half without the marble onto the marble's half. Free, and only once.
    /// Refused if a block on the flap would land on the marble.
    func fold(_ state: PlayState) -> (state: PlayState, home: Bool)? {
        guard twist == .fold, state.fold == 0 else { return nil }
        let landing = mirror(state.marble)
        guard !solid.contains(landing), !pillows.contains(landing) else { return nil }
        var next = state
        next.fold = state.marble.r >= rows / 2 ? 1 : 2
        return (next, holeCell(next) == state.marble)
    }

    /// Peels the sticker off, uncovering the real hole. Free, and only once.
    func peel(_ state: PlayState) -> (state: PlayState, home: Bool)? {
        guard twist == .peel, !state.peeled else { return nil }
        var next = state
        next.peeled = true
        return (next, holeCell(next) == state.marble)
    }

    private func apply(_ action: Action, _ state: PlayState) -> (state: PlayState, home: Bool)? {
        switch action {
        case .swipe(let direction):
            guard let result = move(state, direction) else { return nil }
            return (result.state, result.rolledIn || result.caught)
        case .fold: return fold(state)
        case .peel: return peel(state)
        }
    }

    /// The way home with the fewest swipes (folding and peeling are free), or nil if there is none.
    func solution(from first: PlayState) -> [Action]? {
        let actions: [Action] = [.swipe(.right), .swipe(.left), .swipe(.up), .swipe(.down), .fold, .peel]
        var best: [PlayState: Int] = [first: 0]
        var back: [PlayState: (PlayState, Action)] = [:]
        func path(to state: PlayState) -> [Action] {
            var list: [Action] = []
            var current = state
            while let (previous, action) = back[current] {
                list.append(action)
                current = previous
            }
            return list.reversed()
        }
        var frontier = [first]
        var cost = 0
        while !frontier.isEmpty {
            var next: [PlayState] = []
            var found: [Action]?
            var i = 0
            while i < frontier.count {
                let state = frontier[i]
                i += 1
                guard best[state] == cost else { continue }
                for action in actions {
                    guard let (after, home) = apply(action, state) else { continue }
                    let free = action.direction == nil
                    if home {
                        // A free finish can't be beaten; a swiped one might be, by a free one later in this layer.
                        if free { return path(to: state) + [action] }
                        if found == nil { found = path(to: state) + [action] }
                        continue
                    }
                    let newCost = free ? cost : cost + 1
                    if let known = best[after], known <= newCost { continue }
                    best[after] = newCost
                    back[after] = (state, action)
                    if free { frontier.append(after) } else { next.append(after) }
                }
            }
            if let found { return found }
            frontier = next
            cost += 1
        }
        return nil
    }

    /// Just the swipes of the solution, for twists whose marble rolls home by itself.
    func swipes(from state: PlayState) -> [Direction]? {
        solution(from: state)?.compactMap(\.direction)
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
        case .dice: return 6 + Double(par) * 1.4
        case .bigscreen: return 8 + Double(par) * 1.5
        case .peel, .fold: return 7 + Double(par) * 1.4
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

extension Level {
    /// A plain slide from a cell, for the home screen's demo board.
    func slide(from cell: Cell, _ direction: Direction) -> (end: Cell, intoHole: Bool) {
        var state = initialState
        state.marble = cell
        guard let result = move(state, direction), let end = result.route.last else { return (cell, false) }
        return (end, result.rolledIn)
    }

    /// The swipes home from a cell, for the home screen's demo board.
    func solution(from cell: Cell) -> [Direction]? {
        var state = initialState
        state.marble = cell
        return swipes(from: state)
    }
}
