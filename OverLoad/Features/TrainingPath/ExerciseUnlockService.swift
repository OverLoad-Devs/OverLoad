import Foundation

/// Per-exercise success streaks and variation unlocks. Pure; state is passed in and returned.
enum ExerciseUnlockService {
    /// A target is met when at least the planned number of sets reach the target reps.
    /// Weight is not part of the target; Load Coach handles load.
    static func hitTarget(_ result: ExerciseResult, setCount: Int, targetReps: Int) -> Bool {
        result.reps.filter { $0 >= targetReps }.count >= setCount
    }

    /// A hit extends the streak and a miss resets it. Reaching the streak goal unlocks `nextTier`
    /// (when there is one) and starts a fresh streak. Unlocked tiers never go down.
    static func apply(hit: Bool, to state: StreakState, nextTier: Int?) -> StreakState {
        var updated = state
        guard hit else {
            updated.streak = 0
            return updated
        }
        updated.streak += 1
        if updated.streak >= TrainingPathConfig.unlockStreak {
            if let nextTier {
                updated.unlockedTier = max(updated.unlockedTier, nextTier)
                updated.streak = 0
            } else {
                updated.streak = TrainingPathConfig.unlockStreak
            }
        }
        return updated
    }

    /// Groups a session's valid sets by exercise name.
    static func results(from sets: [(name: String, reps: Int)]) -> [String: ExerciseResult] {
        Dictionary(grouping: sets.filter { $0.reps > 0 }, by: { $0.name }).mapValues { group in
            ExerciseResult(exerciseName: group[0].name, reps: group.map { $0.reps })
        }
    }
}
