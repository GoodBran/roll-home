// swiftc RollHome/Game/{Levels,Hints}.swift tools/check_hints.swift -o /tmp/check-hints && /tmp/check-hints
import Foundation

@main
struct HintCheck {
    static func main() {
        let levels = Level.loadAll(from: URL(fileURLWithPath: "RollHome/Resources/levels.json"))
        precondition(levels.count == 65)
        var seen = Set<Twist>()
        var repeats = 0
        for level in levels {
            var plan = HintPlan(level: level)
            if level.isPlain {
                precondition(plan.request(at: 3600) == nil)
                continue
            }
            let clues = level.trick?.clues ?? level.control.clues ?? level.twist.clues
            precondition(!clues.first.isEmpty && !clues.second.isEmpty && clues.first != clues.second)
            if level.twist != .none, !seen.insert(level.twist).inserted {
                let later = level.twist.returningClues
                precondition(later.first != clues.first && later.second != clues.second)
                repeats += 1
            }
            let ready = max(20, level.silverTime)
            precondition(plan.request(at: 0) == nil)
            precondition(plan.request(at: ready) == nil)
            precondition(plan.offer(at: ready.nextUp) == .first)

            // Even a very long wait leaves the first clue untouched. Double taps
            // and more waiting cannot turn a clue into a demonstration.
            precondition(plan.offer(at: 600) == .first)
            precondition(plan.request(at: 600) == .first)
            precondition(plan.request(at: 600) == nil)
            precondition(plan.request(at: 607.9) == nil)
            precondition(plan.offer(at: 608.1) == .second)
            precondition(plan.request(at: 1200) == .second)
            precondition(plan.request(at: 1211.9) == nil)
            precondition(plan.offer(at: 1212.1) == .example)
            precondition(plan.request(at: 1800) == .example)
            precondition(plan.request(at: 3600) == nil)
            precondition(HintPlan(level: level).offer(at: 600) == .first)
        }
        let twistCount = levels.filter { !$0.isPlain }.count
        precondition(twistCount == 63 && repeats == 10)
        print("Passed \(twistCount) twist levels with \(repeats) returning clue pairs and \(levels.count - twistCount) plain boards.")
    }
}
