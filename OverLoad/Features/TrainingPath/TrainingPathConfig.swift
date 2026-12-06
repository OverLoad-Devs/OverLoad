import Foundation

/// Starter policy; the Training Path team owns tuning these values.
enum TrainingPathConfig {
    static let phaseWeeks = 4
    static let recoveryWeeks = 1
    static let advanceThreshold = 0.8
    static let unlockStreak = 3
    static let daysPerWeek = 2...5
    /// Days per week at which the path switches from full-body A/B to an upper/lower split.
    static let splitThreshold = 4
    static let levelNames = ["Foundation", "Development", "Performance"]
    static let secondsPerWeek: TimeInterval = 7 * 24 * 60 * 60

    static func phasesPerLevel(_ experience: TrainingExperience) -> Int {
        experience == .beginner ? 2 : 1
    }

    /// Sets × target reps for a goal at a level index. Later levels add one set each.
    static func prescription(goal: FitnessGoal, levelIndex: Int) -> (sets: Int, reps: Int) {
        let base: (sets: Int, reps: Int)
        switch goal {
        case .strength: base = (4, 6)
        case .muscle: base = (3, 10)
        case .endurance: base = (3, 15)
        case .general: base = (3, 12)
        }
        return (min(10, max(1, base.sets - 1 + levelIndex)), base.reps)
    }

    /// Spread-out weekdays (Calendar numbering, 1 = Sunday) for profiles saved before setup
    /// asked for specific days.
    static func defaultTrainingDays(count: Int) -> [Int] {
        switch count {
        case ...2: return [2, 5]
        case 3: return [2, 4, 6]
        case 4: return [2, 3, 5, 6]
        default: return [2, 3, 4, 5, 6]
        }
    }
}
