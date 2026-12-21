import Foundation

/// One clock for the whole slide. Positions are measured in cells, independent of
/// screen size and frame rate. The solver still owns every destination.
struct RollMotion {
    struct Leg {
        let from: Cell
        let to: Cell
        let direction: Direction
        let start: TimeInterval
        let end: TimeInterval
        var pressesPillow: Bool { from == to }
        var wraps: Bool { abs(from.c - to.c) + abs(from.r - to.r) > 1 }
    }

    struct Sample {
        let leg: Int
        let anchor: Cell
        let offset: Double
        /// Signed travel from the beginning of this leg, continuous across a wrap.
        let travel: Double
        let opacity: Double
    }

    let legs: [Leg]
    let duration: TimeInterval

    init(start: Cell, route: [Cell], swipe: Direction, pillows: Set<Cell>, secondsPerCell: TimeInterval) {
        precondition(!route.isEmpty)
        let interval = secondsPerCell + 0.045 / Double(route.count)
        var time = 0.0
        var previous = start
        var heading = swipe
        var legs = [Leg]()
        for spot in route {
            let dc = spot.c - previous.c, dr = spot.r - previous.r
            // A wrap is a single step, still travelling in the original direction.
            let direction = Direction.allCases.first { $0.step.dc == dc && $0.step.dr == dr } ?? heading
            // An arrow can also reverse a roll, without compressing a pillow.
            if direction == heading.opposite,
               pillows.contains(Cell(c: previous.c + heading.step.dc, r: previous.r + heading.step.dr)) {
                legs.append(Leg(from: previous, to: previous, direction: heading, start: time, end: time + 0.07))
                time += 0.07
            }
            legs.append(Leg(from: previous, to: spot, direction: direction, start: time, end: time + interval))
            time += interval
            previous = spot
            heading = direction
        }
        self.legs = legs
        duration = time
    }

    /// Start with momentum, then blend into cruising speed over the first 32 ms.
    static func launch(_ fraction: Double, duration: TimeInterval) -> Double {
        let ramp = min(0.5, 0.032 / duration)
        let t = min(fraction, ramp)
        return (fraction - 0.24 * t * (1 - 0.5 * t / ramp)) / (1 - 0.12 * ramp)
    }

    func sample(at seconds: TimeInterval) -> Sample {
        let index = legs.firstIndex { seconds < $0.end } ?? (legs.count - 1)
        let leg = legs[index]
        let length = leg.end - leg.start
        var t = min(1, max(0, (seconds - leg.start) / length))
        if leg.pressesPillow {
            let press = 0.18 * 4 * t * (1 - t)
            return Sample(leg: index, anchor: leg.from, offset: press, travel: press, opacity: 1)
        }
        if index == 0 { t = Self.launch(t, duration: length) }
        if leg.wraps {
            // Meet at the two edges without stopping to fade back in.
            return Sample(leg: index, anchor: t < 0.5 ? leg.from : leg.to, offset: t < 0.5 ? t : t - 1, travel: t,
                          opacity: min(1, abs(t - 0.5) * 2.6))
        }
        return Sample(leg: index, anchor: leg.from, offset: t, travel: t, opacity: 1)
    }
}
