import Foundation

enum FitnessGoal: String, Codable, CaseIterable, Identifiable {
    case muscle, strength, endurance, general
    var id: String { rawValue }
    var title: String {
        switch self {
        case .muscle: return "Build muscle"
        case .strength: return "Improve strength"
        case .endurance: return "Increase endurance"
        case .general: return "Overall fitness"
        }
    }

    var symbol: String {
        switch self {
        case .muscle: return "figure.strengthtraining.traditional"
        case .strength: return "dumbbell.fill"
        case .endurance: return "figure.run"
        case .general: return "figure.mixed.cardio"
        }
    }

    /// One line for the goal card; the rep target comes from the configured prescription.
    var summary: String {
        let reps = TrainingPathConfig.prescription(goal: self, levelIndex: 0).reps
        let blurb: String
        switch self {
        case .muscle: blurb = "Moderate weights for size"
        case .strength: blurb = "Heavier sets, fewer reps"
        case .endurance: blurb = "Lighter sets that last longer"
        case .general: blurb = "A bit of everything"
        }
        return "\(blurb) · \(reps) reps"
    }
}

enum TrainingExperience: String, Codable, CaseIterable, Identifiable {
    case beginner, intermediate
    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var summary: String {
        let phases = TrainingPathConfig.phasesPerLevel(self)
        let pace = self == .beginner ? "so you build a base before moving up" : "so you move up sooner"
        return "\(phases) phase\(phases == 1 ? "" : "s") per level, \(pace)."
    }
}

enum TrainingEquipment: String, Codable, CaseIterable, Identifiable {
    /// Coarse categories saved by profiles created before the gym step. Read them through
    /// `expandingLegacy`; setup never offers them.
    case bodyweight, machines
    case dumbbells, barbell, bench, squatRack, pullUpBar, cableMachine, legPress
    /// Saved with the profile, but Training Path plans strength work only.
    case treadmill, bike

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bodyweight: return "Bodyweight"
        case .machines: return "Machines & cables"
        case .dumbbells: return "Dumbbells"
        case .barbell: return "Barbell"
        case .bench: return "Bench"
        case .squatRack: return "Squat rack"
        case .pullUpBar: return "Pull-up bar"
        case .cableMachine: return "Cable machine"
        case .legPress: return "Leg press"
        case .treadmill: return "Treadmill"
        case .bike: return "Exercise bike"
        }
    }

    var isCardio: Bool { self == .treadmill || self == .bike }
    var isLegacy: Bool { self == .bodyweight || self == .machines }

    /// The pieces setup offers, in display order.
    static let gymItems: [TrainingEquipment] = [.dumbbells, .barbell, .bench, .squatRack, .pullUpBar,
                                                .cableMachine, .legPress, .treadmill, .bike]

    /// Translates a pre-gym-step profile into individual items so its plan stays the same:
    /// a barbell implied a bench and rack, machines meant cables and a leg press, and pull-ups
    /// counted as bodyweight.
    static func expandingLegacy(_ saved: [TrainingEquipment]) -> Set<TrainingEquipment> {
        var items: Set<TrainingEquipment> = [.pullUpBar]
        for item in saved {
            switch item {
            case .bodyweight: break
            case .barbell: items.formUnion([.barbell, .bench, .squatRack])
            case .machines: items.formUnion([.cableMachine, .legPress])
            default: items.insert(item)
            }
        }
        return items
    }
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

    var summary: String {
        switch self {
        case .balanced: return "Even work for your upper and lower body."
        case .upper: return "Extra pressing, pulling and arm work."
        case .lower: return "Extra squats and hinges for your legs."
        }
    }
}

/// The user inputs that personalize a path, as plain values for the pure services.
struct ProfileInput: Equatable {
    var goal: FitnessGoal
    var experience: TrainingExperience
    var daysPerWeek: Int
    var equipment: Set<TrainingEquipment>
    var focus: TrainingFocus
    /// Weekdays the user can train, in Calendar numbering (1 = Sunday). Only setup reads them;
    /// generation uses `daysPerWeek`.
    var trainingDays: [Int] = []

    /// Items that can meet exercise requirements. Exercises with no requirement need nothing,
    /// so an empty set means bodyweight only.
    var availableEquipment: Set<TrainingEquipment> { equipment }
}

/// One exercise in a planned workout. `tier` indexes into its variation ladder; `nil` marks an
/// equipment alternative that stands in when no tier fits the user's equipment.
struct PathExercise: Equatable {
    let ladderID: String
    let exerciseName: String
    let tier: Int?
    let setCount: Int
    let targetReps: Int

    var isAlternative: Bool { tier == nil }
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
