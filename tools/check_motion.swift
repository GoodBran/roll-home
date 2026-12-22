// swiftc RollHome/Game/{Levels,RollMotion}.swift tools/check_motion.swift -o /tmp/check-motion
import Foundation

@main
struct MotionCheck {
    static func main() {
        let levels = Level.loadAll(from: URL(fileURLWithPath: "RollHome/Resources/levels.json"))
        precondition(levels.count == 63)
        var slides = 0, wraps = 0, bounces = 0
        for level in levels where ![.tilt, .breeze, .dice].contains(level.twist) {
            var pending = [level.initialState]
            var seen = Set<PlayState>()
            while let state = pending.popLast() {
                guard seen.insert(state).inserted else { continue }
                if let next = level.fold(state), !next.home { pending.append(next.state) }
                if let next = level.peel(state), !next.home { pending.append(next.state) }
                for direction in Direction.allCases {
                    guard let move = level.move(state, direction) else { continue }
                    if !move.rolledIn && !move.caught { pending.append(move.state) }
                    let roll = RollMotion(start: state.marble, route: move.route, swipe: direction,
                                          pillows: level.pillows, secondsPerCell: 0.036)
                    precondition(roll.legs.filter { !$0.pressesPillow }.map(\.to) == move.route)
                    let end = roll.sample(at: roll.duration)
                    precondition(end.travel == 1 && end.opacity == 1)
                    for leg in roll.legs {
                        let middle = roll.sample(at: (leg.start + leg.end) / 2)
                        if leg.wraps {
                            wraps += 1
                            precondition(level.twist == .wrap && leg.direction == direction)
                            precondition(middle.opacity < 0.2 && abs(middle.offset) <= 0.5)
                        }
                        if leg.pressesPillow {
                            bounces += 1
                            precondition(level.twist == .pillow && abs(middle.offset - 0.18) < 0.001)
                        }
                    }
                    for fps in [30.0, 60.0, 120.0] {
                        let frame = 1 / fps
                        precondition(roll.sample(at: frame).travel > 0)
                        var previous = roll.sample(at: 0)
                        for t in stride(from: frame, through: roll.duration + frame, by: frame) {
                            let current = roll.sample(at: t)
                            precondition(current.leg >= previous.leg)
                            if current.leg == previous.leg, !roll.legs[current.leg].pressesPillow {
                                precondition(current.travel >= previous.travel)
                            }
                            previous = current
                        }
                    }
                    slides += 1
                }
            }
        }
        precondition(wraps > 0 && bounces > 0)
        print("Passed \(slides) slides at 30, 60 and 120 Hz, including \(wraps) wraps and \(bounces) pillow bounces.")
    }
}
