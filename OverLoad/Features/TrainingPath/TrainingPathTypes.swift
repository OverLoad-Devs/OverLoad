import Foundation

enum FitnessGoal: String, Codable, CaseIterable, Identifiable {
    case strength, muscle, general
    var id: String { rawValue }
    var title: String {
        switch self {
        case .strength: return "Get stronger"
        case .muscle: return "Build muscle"
        case .general: return "General fitness"
        }
    }
}

enum TrainingExperience: String, Codable, CaseIterable, Identifiable {
    case beginner, intermediate
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum TrainingEquipment: String, Codable, CaseIterable, Identifiable {
    case bodyweight, dumbbells, barbell, machines
    var id: String { rawValue }
    var title: String { self == .machines ? "Machines & cables" : rawValue.capitalized }
}

enum TrainingFocus: String, Codable, CaseIterable, Identifiable {
    case balanced, upper, lower
    var id: String { rawValue }
    var title: String {
        switch self {
        case .balanced: return "Balanced"
        case .upper: return "Upper body"
        case .lower: return "Lower body"
        }
    }
}

/// The five user inputs that personalize a path, as plain values for the pure services.
struct ProfileInput: Equatable {
    var goal: FitnessGoal
    var experience: TrainingExperience
    var daysPerWeek: Int
    var equipment: Set<TrainingEquipment>
    var focus: TrainingFocus

    /// Bodyweight movements are always possible, whatever else the user selected.
    var availableEquipment: Set<TrainingEquipment> { equipment.union([.bodyweight]) }
}

/// One exercise in a planned workout. `tier` indexes into its variation ladder.
struct PathExercise: Equatable {
    let ladderID: String
    let exerciseName: String
    let tier: Int
    let setCount: Int
    let targetReps: Int
}

struct PathWorkout: Equatable {
    let title: String
    let exercises: [PathExercise]
}

struct TrainingPhase: Equatable {
    let number: Int
    let weeks: Int
    let workoutsPerWeek: Int
    let workouts: [PathWorkout]
}

struct TrainingLevel: Equatable {
    let number: Int
    let name: String
    let phases: [TrainingPhase]
}

struct TrainingPath: Equatable {
    let levels: [TrainingLevel]

    var totalPhases: Int { levels.reduce(0) { $0 + $1.phases.count } }

    func phase(level: Int, phase: Int) -> TrainingPhase? {
        guard levels.indices.contains(level), levels[level].phases.indices.contains(phase) else { return nil }
        return levels[level].phases[phase]
    }

    /// Number of phases before the given position, for milestone progress.
    func phasesBefore(level: Int, phase: Int) -> Int {
        levels.prefix(level).reduce(0) { $0 + $1.phases.count } + phase
    }
}

/// One exercise's logged reps in a single saved session (derived from `WorkoutSet`).
struct ExerciseResult: Equatable {
    let exerciseName: String
    let reps: [Int]
}

/// Exercises of increasing difficulty, easiest first.
struct VariationLadder: Equatable {
    let id: String
    let title: String
    let tiers: [String]
}

struct StreakState: Equatable {
    var streak: Int = 0
    var unlockedTier: Int = 0
}
