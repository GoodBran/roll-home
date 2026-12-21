// Run the shipped rules, including the actual gestures suggested to the player.
// swiftc RollHome/Game/Levels.swift tools/check_game.swift -o /tmp/check-game && /tmp/check-game
import Foundation
import CoreGraphics

@main
struct GameCheck {
    static func main() {
        let levels = Level.loadAll(from: URL(fileURLWithPath: "RollHome/Resources/levels.json"))
        precondition(levels.count == 65)
        precondition(levels.suffix(20).compactMap(\.trick) == Trick.allCases)
        precondition(levels.prefix(45).allSatisfy { $0.trick == nil })
        precondition(levels[50].start == levels[51].start && levels[50].hole == levels[51].hole)
        precondition(levels[50].solid == levels[51].solid)
        precondition(levels[53].initialState.copycat != nil && levels[53].trap != nil)
        precondition(levels[55].holes.count == 4 && levels[58].gates.count == 3)
        let trace = levels[51].bridgeTrace()
        precondition(trace.first == levels[50].start && trace.last == levels[50].hole)
        for (a,b) in zip(trace,trace.dropFirst()) {
            precondition(a.heading(to: b).opposite == b.heading(to: a))
        }
        let escape = levels[47]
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
        // Build 5 shortest paths, including the first input on Lag.
        let previous = [
            1, 3, 3, 3, 0, 4, 4, 4, 3,
            4, 5, 5, 4, 0, 6, 5, 6, 5,
            5, 4, 5, 7, 4, 5, 5, 6, 5,
            6, 4, 4, 3, 6, 5, 8, 7, 6,
            7, 7, 2, 9, 8, 5, 6, 6, 7,
        ]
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
            precondition(level.isPlain == (number <= 2))
            if number <= 45 {
                precondition(number <= 2 ? par == previous[index] : par > previous[index])
            } else {
                precondition(level.par > 0)
                if [.bridge, .shrink, .erase, .flatten, .quake, .restart].contains(level.trick) {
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

        // A wrong turn on the tutorial board, a flipped horizontal input,
        // and two premature folds all leave the marble stranded.
        checkDeadEnd(levels[0], [.left, .up, .right])
        checkDeadEnd(levels[5], [.right])
        for i in [29, 42] {
            let level = levels[i]
            let folded = level.fold(level.initialState)!
            precondition(!folded.home && level.hint(from: folded.state, moves: 0, pending: nil) == nil)
        }
        print("Passed 65 star checks, 63 underlying grid routes and 4 dead ends.")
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

    static func checkDeadEnd(_ level: Level, _ headings: [Direction]) {
        let state = headings.reduce(level.initialState) { level.move($0, $1)!.state }
        precondition(level.hint(from: state, moves: headings.count, pending: nil) == nil)
    }
}
