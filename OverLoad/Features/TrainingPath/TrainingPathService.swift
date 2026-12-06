import Foundation

/// Generates a deterministic personalized path from the profile and current variation unlocks.
enum TrainingPathService {
    private typealias DayPlan = (title: String, ladders: [String])

    private static func days(for profile: ProfileInput) -> [DayPlan] {
        if profile.daysPerWeek >= TrainingPathConfig.splitThreshold {
            switch profile.focus {
            case .balanced:
                return [("Upper", ["horizontalPush", "horizontalPull", "verticalPush", "verticalPull"]),
                        ("Lower", ["squat", "hinge", "calves", "core"])]
            case .upper:
                return [("Upper", ["horizontalPush", "horizontalPull", "verticalPush", "verticalPull", "biceps", "triceps"]),
                        ("Lower", ["squat", "hinge", "core"])]
            case .lower:
                return [("Upper", ["horizontalPush", "horizontalPull", "verticalPull"]),
                        ("Lower", ["squat", "hinge", "calves", "core"])]
            }
        }
        switch profile.focus {
        case .balanced:
            return [("Day A", ["squat", "horizontalPush", "horizontalPull", "core"]),
                    ("Day B", ["hinge", "verticalPush", "verticalPull", "calves"])]
        case .upper:
            return [("Day A", ["horizontalPush", "horizontalPull", "squat", "triceps"]),
                    ("Day B", ["verticalPush", "verticalPull", "hinge", "biceps", "shoulders"])]
        case .lower:
            return [("Day A", ["squat", "hinge", "horizontalPush", "calves"]),
                    ("Day B", ["squat", "hinge", "verticalPull", "core"])]
        }
    }

    /// Exercises for one day at a level. A ladder with no tier for the user's equipment uses its
    /// preferred available alternative, and is skipped when there is none.
    static func workouts(for profile: ProfileInput, levelIndex: Int, unlockedTiers: [String: Int]) -> [PathWorkout] {
        let dose = TrainingPathConfig.prescription(goal: profile.goal, levelIndex: levelIndex)
        let equipment = profile.availableEquipment
        return days(for: profile).compactMap { day -> PathWorkout? in
            let exercises = day.ladders.compactMap { id -> PathExercise? in
                guard let ladder = ExerciseCatalog.ladder(id) else { return nil }
                if let tier = ExerciseCatalog.activeTier(ladder, equipment: equipment, unlocked: unlockedTiers[id] ?? 0) {
                    return PathExercise(ladderID: id, exerciseName: ladder.tiers[tier], tier: tier,
                                        setCount: dose.sets, targetReps: dose.reps)
                }
                guard let alternative = ExerciseCatalog.alternative(for: ladder, equipment: equipment) else { return nil }
                return PathExercise(ladderID: id, exerciseName: alternative, tier: nil,
                                    setCount: dose.sets, targetReps: dose.reps)
            }
            return exercises.isEmpty ? nil : PathWorkout(title: day.title, exercises: exercises)
        }
    }

    static func generate(profile: ProfileInput, unlockedTiers: [String: Int] = [:]) -> TrainingPath {
        let phaseCount = TrainingPathConfig.phasesPerLevel(profile.experience)
        let levels = TrainingPathConfig.levelNames.enumerated().map { levelIndex, name in
            let levelWorkouts = Self.workouts(for: profile, levelIndex: levelIndex, unlockedTiers: unlockedTiers)
            let phases = (0..<phaseCount).map { phaseIndex in
                TrainingPhase(number: phaseIndex + 1, weeks: TrainingPathConfig.phaseWeeks,
                              workoutsPerWeek: profile.daysPerWeek, workouts: levelWorkouts)
            }
            return TrainingLevel(number: levelIndex + 1, name: name, phases: phases)
        }
        return TrainingPath(levels: levels)
    }
}
