// Run the shipped rules, including the actual gestures suggested to the player.
// swiftc RollHome/Game/Levels.swift tools/check_game.swift -o /tmp/check-game && /tmp/check-game
import Foundation
import CoreGraphics

@main
struct GameCheck {
    static func main() {
        let levels = Level.loadAll(from: URL(fileURLWithPath: "RollHome/Resources/levels.json"))
        // Seven pages of nine, each puzzle named once.
        precondition(levels.count == 63)
        precondition(Set(levels.map(\.id)).count == 63 && levels.allSatisfy { !$0.id.isEmpty })
        // The tricks fill the last two chapters, in the order the enum lists them.
        precondition(levels.suffix(18).compactMap(\.trick) == Trick.allCases)
        precondition(levels.prefix(45).allSatisfy { $0.trick == nil })
        checkLessons(levels)
        checkMigration(levels)
        func level(_ trick: Trick) -> Level { levels.first { $0.trick == trick }! }

        // Déjà Vu replays the board before it, backwards.
        let bridge = level(.bridge), deja = level(.deja)
        precondition(levels.firstIndex { $0.trick == .deja }! == levels.firstIndex { $0.trick == .bridge }! + 1)
        precondition(bridge.start == deja.start && bridge.hole == deja.hole && bridge.solid == deja.solid)
        precondition(level(.jealous).initialState.copycat != nil && level(.jealous).trap != nil)
        precondition(level(.rewind).holes.count == 4)
        precondition(level(.eclipse).partner != nil)
        let trace = deja.bridgeTrace()
        precondition(trace.first == bridge.start && trace.last == bridge.hole)
        for (a, b) in zip(trace, trace.dropFirst()) {
            precondition(a.heading(to: b).opposite == b.heading(to: a))
        }
        // The marble must not start on the corner of the sticker the player has to grab.
        let peel = levels.first { $0.twist == .peel }!
        precondition(peel.start.c < peel.cols - 2 || peel.start.r < peel.rows - 2)
        // The earthquake hides the first block, so nothing may be joined to it.
        let quake = level(.quake)
        let loose = quake.blocks.sorted { ($0.r, $0.c) < ($1.r, $1.c) }[0]
        precondition(!quake.blocks.contains(Cell(c: loose.c + 1, r: loose.r)) && !quake.blocks.contains(Cell(c: loose.c, r: loose.r + 1)))
        let escape = level(.escape)
        var confined = [escape.initialState]
        var seen = Set<PlayState>()
        while let state = confined.popLast() {
            guard seen.insert(state).inserted else { continue }
            for heading in Direction.allCases {
                guard let roll = escape.move(state, heading),
                      !roll.route.contains(where: escape.onRim) else { continue }
                precondition(!roll.rolledIn, "The escape must require leaving the tray")
                confined.append(roll.state)
            }
        }
        precondition(levels.filter { $0.twist.needsUnlock }.count == 7)
        for (index, level) in levels.enumerated() {
            let number = index + 1
            let par = level.movePar
            precondition(level.stars(moves: par, seconds: level.goldTime) == 3)
            precondition(level.stars(moves: par, seconds: level.goldTime.nextUp) == 2)
            precondition(level.stars(moves: par + 2, seconds: level.silverTime) == 2)
            precondition(level.stars(moves: 0, seconds: level.silverTime.nextUp) == 1)
            precondition(level.stars(moves: par + 1, seconds: 0) == (level.countsMoves ? 2 : 3))
            precondition(level.stars(moves: par + 3, seconds: 0) == (level.countsMoves ? 1 : 3))
            if level.twist == .tilt || level.twist == .breeze { continue }
            precondition(level.par > 0)
            precondition(level.isPlain == (number <= 3))
            if [.bridge, .shrink, .erase, .quake].contains(level.trick) {
                precondition(!level.gates.isEmpty)
                let path = level.solution(from: level.initialState)!
                var state = level.initialState
                var crossed = Set<Cell>()
                for action in path {
                    let roll = level.move(state, action.direction!)!
                    crossed.formUnion(roll.route)
                    state = roll.state
                }
                precondition(Set(level.gates).isSubset(of: crossed))
            }
            for count in 0..<4 {
                let headings = Direction.allCases.map { level.mapped($0, after: count) }
                precondition(Set(headings).count == 4)
            }
            checkRoute(level, number: number)
        }

        precondition(Control.cross.mapped(.up, after: 0) == .right)
        precondition(Control.cross.mapped(.right, after: 0) == .up)
        precondition(Control.counterturn.mapped(.up, after: 1) == .left)
        precondition(Control.alternate.mapped(.right, after: 0) == .right)
        precondition(Control.alternate.mapped(.right, after: 1) == .left)
        precondition(Control.handoff.startsAtHole(after: 0) && !Control.handoff.startsAtHole(after: 1))
        for rule in [Control.sling, .tap, .chase] {
            precondition(rule.mapped(.up, after: 2) == .down)
        }
        var drag = Boomerang()
        drag.drag(from: .zero, to: CGPoint(x: 30, y: 0))
        precondition(drag.release(from: .zero, at: .zero) == nil)
        let aim = CGPoint(x: 0, y: 50)
        drag.drag(from: .zero, to: aim)
        precondition(drag.release(from: .zero, at: aim) == nil)
        drag.drag(from: .zero, to: CGPoint(x: -20, y: 0))
        precondition(drag.release(from: .zero, at: CGPoint(x: -15, y: 0)) == aim)

        // Nobody gets stranded in the first chapter. Later boards may, and the hint must notice.
        for level in levels.prefix(9) where level.twist != .tilt {
            precondition(strandedPosition(level) == nil, "\(level.id) can strand the marble")
        }
        let risky = levels.dropFirst(9).filter { $0.twist != .dice && $0.countsMoves }.compactMap { level in
            strandedPosition(level).map { (level, $0) }
        }
        precondition(risky.count >= 4)
        for (level, state) in risky { precondition(level.hint(from: state, moves: 0, pending: nil) == nil) }
        let folding = levels.first { $0.twist == .fold }!
        let folded = folding.fold(folding.initialState)!
        precondition(!folded.home && folding.hint(from: folded.state, moves: 0, pending: nil) == nil)
        print("Passed 63 star checks, 61 grid routes, \(risky.count) boards with dead ends, lesson order and save migration.")
    }

    /// Every board trick appears on its own before it is paired with a finger rule.
    static func checkLessons(_ levels: [Level]) {
        var alone = Set<Twist>()
        for level in levels where level.twist != .none {
            if level.control == .swipe || level.twist == .whoshome { alone.insert(level.twist) }
            precondition(alone.contains(level.twist), "\(level.id) comes before its lesson")
        }
    }

    /// Stars follow the puzzle, not its number, and nothing already open closes again.
    static func checkMigration(_ levels: [Level]) {
        let ids = Set(levels.map(\.id))
        let kept = Progress.oldCampaign.compactMap { $0 }
        precondition(Progress.oldCampaign.count == 65)
        precondition(kept.allSatisfy(ids.contains) && Set(kept).count == kept.count)
        let moved = Progress.carriedOver(from: [
            "unlocked": 11, "stars.1": 3, "stars.4": 2, "stars.9": 3, "stars.28": 3,
            "perfectTime.2": 41, "perfectTime.campaign6.9": 120, "perfectTime.campaign6.4": 99,
        ])
        precondition(moved["stars.plain1"] as? Int == 3 && moved["stars.whoshome"] as? Int == 2 && moved["stars.turn"] as? Int == 3)
        precondition(moved["best.plain3"] as? Int == 41 && moved["best.turn"] as? Int == 120)
        // A new board starts with a clean time.
        precondition(moved["best.whoshome"] == nil)
        precondition(moved["open.sling"] as? Bool == true && moved["open.lag"] == nil && moved["foundMissing"] == nil)
        precondition(Progress.carriedOver(from: ["unlocked": 47])["foundMissing"] as? Bool == true)
        precondition(Progress.carriedOver(from: [:]).isEmpty)
    }

    /// A reachable position with no way home, if the board has one.
    static func strandedPosition(_ level: Level) -> PlayState? {
        var order = [level.initialState]
        var from: [PlayState: [PlayState]] = [:]
        var seen: Set<PlayState> = [level.initialState]
        var home = Set<PlayState>()
        var i = 0
        while i < order.count {
            let state = order[i]
            i += 1
            var next = Direction.allCases.compactMap { level.move(state, $0) }.map { ($0.state, $0.rolledIn || $0.caught) }
            if let folded = level.fold(state) { next.append((folded.state, folded.home)) }
            if let peeled = level.peel(state) { next.append((peeled.state, peeled.home)) }
            for (after, done) in next {
                if done { home.insert(state); continue }
                from[after, default: []].append(state)
                if seen.insert(after).inserted { order.append(after) }
            }
        }
        var todo = Array(home)
        while let state = todo.popLast() {
            for before in from[state] ?? [] where home.insert(before).inserted { todo.append(before) }
        }
        return order.first { !home.contains($0) }
    }

    static func checkRoute(_ level: Level, number: Int) {
        var state = level.initialState
        var moves = level.trick == .rewind ? 3 : 0
        var pending: Direction?
        var won = false
        // Allow a free peel or fold. The lag board includes its first input in par.
        for _ in 0...level.movePar {
            guard let action = level.hint(from: state, moves: moves, pending: pending) else {
                fatalError("Missing hint on level \(number)")
            }
            switch action {
            case .swipe(let swipe):
                var direction = level.mapped(swipe, after: moves)
                moves += 1
                if level.twist == .lag {
                    let previous = pending
                    pending = swipe
                    guard let previous else { continue }
                    direction = previous
                }
                guard let result = level.move(state, direction) else {
                    fatalError("Hint ran into a wall on level \(number)")
                }
                state = result.state
                won = result.rolledIn || result.caught
                if won, level.trick == .jealous { precondition(state.copycat == nil) }
            case .peel:
                (state, won) = level.peel(state)!
            case .fold:
                (state, won) = level.fold(state)!
            }
            if won { break }
        }
        precondition(won && moves == level.movePar, "Hint route missed par on level \(number)")
    }
}
