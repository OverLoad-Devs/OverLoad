import Foundation

struct WorkoutExerciseAdvice: Identifiable {
    let id: UUID
    let name: String
    let previousWeight: Double
    let suggestion: Suggestion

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

    var headline: String {
        if advice.contains(where: { $0.suggestion.weight < $0.previousWeight }) {
            return "Adjust your targets next time"
        }
        if advice.contains(where: { $0.suggestion.status == .plateau }) {
            if advice.contains(where: { $0.suggestion.status == .progress }) {
                return "Progress some lifts; build reps on others"
            }
            return "Build reps before adding more weight"
        }
        if advice.contains(where: { $0.suggestion.status == .progress }) {
            return "Ready to progress next time"
        }
        return "Stay steady and build reps"
    }

    var summary: String {
        let lighter = advice.filter { $0.suggestion.weight < $0.previousWeight }
        let increase = advice.filter { $0.suggestion.status == .progress }
        let plateau = advice.filter { $0.suggestion.status == .plateau }
        let hold = advice.filter { $0.suggestion.status == .hold || ($0.suggestion.status == .deload && $0.suggestion.weight == $0.previousWeight) }
        var sentences: [String] = []
        if !lighter.isEmpty {
            sentences.append("Use the lighter targets below for \(names(lighter)) next time.")
        }
        if !increase.isEmpty {
            sentences.append("You're ready to add weight on \(names(increase)).")
        }
        if !plateau.isEmpty {
            sentences.append("Keep \(names(plateau)) steady while you build reps through the stall.")
        }
        if !hold.isEmpty {
            sentences.append(sentences.isEmpty
                             ? "Keep the same weights next time and aim for the next rep targets."
                             : "Keep the remaining weights steady.")
        }
        return sentences.joined(separator: " ")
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

    private func names(_ items: [WorkoutExerciseAdvice]) -> String {
        if items.count == 1 { return items[0].name }
        if items.count == 2 { return "\(items[0].name) and \(items[1].name)" }
        return "\(items[0].name), \(items[1].name) and \(items.count - 2) more exercises"
    }
}
