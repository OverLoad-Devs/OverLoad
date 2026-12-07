import Foundation

struct WorkoutExerciseAdvice: Identifiable {
    let id: UUID
    let name: String
    let exercise: Exercise
    let previousWeight: Double
    let suggestion: Suggestion
    var history: [[SetRecord]] = []

    var action: String {
        let target = "\(suggestion.weight.formatted()) lb × \(suggestion.reps) reps"
        if suggestion.weight > previousWeight {
            return "Add \((suggestion.weight - previousWeight).formatted()) lb → \(target)"
        }
        if suggestion.weight < previousWeight {
            return "Reduce by \((previousWeight - suggestion.weight).formatted()) lb → \(target)"
        }
        return "Keep \(suggestion.weight.formatted()) lb; aim for \(suggestion.reps) reps"
    }
    var nextStep: String {
        let load = suggestion.weight == 0 ? "bodyweight" : "\(suggestion.weight.formatted()) lb"
        if suggestion.weight > previousWeight {
            return "Next time, try \(load) for \(suggestion.reps) reps."
        }
        if suggestion.weight < previousWeight {
            return "Bring the weight down to \(load) and target \(suggestion.reps) reps next time."
        }
        return "Keep \(load) and aim for \(suggestion.reps) reps next time."
    }

    var observation: String {
        guard let last = history.last, let top = topSet(last) else { return "Here’s your next target for \(name)." }
        let load = top.weight == 0 ? "bodyweight" : "\(top.weight.formatted()) lb"
        if suggestion.status == .progress, last.allSatisfy({ $0.weight == top.weight && $0.reps == top.reps }) {
            return "You reached \(top.reps) reps on all \(last.count) \(name) \(last.count == 1 ? "set" : "sets") at \(load)."
        }
        if history.count >= 2, let previous = topSet(history[history.count - 2]),
           previous.weight == top.weight, top.reps < previous.reps {
            return "Your top \(name) set dropped from \(previous.reps) to \(top.reps) reps at \(load) across your last two workouts."
        }
        let matching = history.reversed().prefix { session in
            guard let best = topSet(session) else { return false }
            return best.weight == top.weight && best.reps == top.reps
        }.count
        if matching >= 3 {
            return "Your top \(name) set has stayed at \(load) for \(top.reps) reps across your last \(matching) workouts."
        }
        return "Your top \(name) set was \(top.reps) reps at \(load)."
    }

    private func topSet(_ sets: [SetRecord]) -> SetRecord? {
        sets.max { $0.weight == $1.weight ? $0.reps < $1.reps : $0.weight < $1.weight }
    }

}

/// A workout-level explanation built from the existing per-exercise engine.
/// Contains plain values only; it never writes changes to logged sets or templates.
struct WorkoutCoachReview: Identifiable {
    let id: String
    let name: String
    let lastDate: Date
    let duration: TimeInterval?
    let sessionCount: Int
    let setCount: Int
    let volume: Double
    let advice: [WorkoutExerciseAdvice]

    private var recapAdvice: [WorkoutExerciseAdvice] {
        // Lead with a rep drop when present; otherwise recognize a progression first.
        let dropping = advice.filter { $0.suggestion.weight < $0.previousWeight && $0.history.count >= 2 && $0.history.suffix(2).allSatisfy { session in
            session.allSatisfy { $0.reps < LoadCoachConfig.repRange.lowerBound }
        } }
        let progressing = advice.filter { $0.suggestion.status == .progress }
        let lead = dropping.first ?? progressing.first ?? priorityAdvice.first
        let ordered = (lead.map { [$0] } ?? []) + priorityAdvice + progressing + advice
        var seen = Set<UUID>()
        return ordered.filter { seen.insert($0.id).inserted }.prefix(2).map { $0 }
    }

    var headline: String {
        guard let focus = recapAdvice.first else { return "Your next workout starts here" }
        if focus.suggestion.status == .progress { return "Your \(focus.name) is moving up" }
        if focus.suggestion.weight < focus.previousWeight { return "Build your \(focus.name) reps back up" }
        return "Keep building your \(focus.name) reps"
    }

    var summary: String {
        recapAdvice.map { "\($0.observation) \($0.nextStep)" }.joined(separator: "\n\n")
    }

    var priorityAdvice: [WorkoutExerciseAdvice] {
        advice.enumerated().sorted {
            let left = priority($0.element.suggestion.status)
            let right = priority($1.element.suggestion.status)
            return left == right ? $0.offset < $1.offset : left < right
        }.prefix(2).map(\.element)
    }

    private func priority(_ status: CoachStatus) -> Int {
        switch status {
        case .deload: return 0
        case .plateau: return 1
        case .progress: return 2
        case .hold: return 3
        }
    }

}
