import Foundation

/// Shared adapter: only completed, saved sessions enter the engine.
enum LoadCoachViewModel {
    static func suggestion(for exercise: Exercise, sessions: [WorkoutSession]) -> Suggestion {
        let history = sessions.sorted { $0.date < $1.date }.compactMap { session -> [SetRecord]? in
            let sets = session.sets.filter { $0.exercise.id == exercise.id }.sorted { $0.orderIndex < $1.orderIndex }
            guard !sets.isEmpty else { return nil }
            return sets.map { SetRecord(reps: $0.reps, weight: $0.weight, date: session.date) }
        }
        return LoadCoachEngine.suggestNext(history: history)
    }

    static func suggestion(for exercise: Exercise, workoutName: String, sessions: [WorkoutSession]) -> Suggestion {
        let matching = sessions.filter { workoutKey($0.name) == workoutKey(workoutName) }
        return suggestion(for: exercise, sessions: matching)
    }

    static func workoutKey(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func recoverySuggestion(sessions: [WorkoutSession]) -> RecoveryWeekSuggestion? {
        let records = sessions.compactMap { session -> [RecoverySetRecord]? in
            let sets = session.sets.compactMap { set -> RecoverySetRecord? in
                guard validSet(set), let targetReps = set.targetReps, targetReps > 0 else { return nil }
                return RecoverySetRecord(
                    exerciseID: set.exercise.id,
                    exerciseName: set.exercise.name,
                    reps: set.reps,
                    targetReps: targetReps,
                    weight: set.weight,
                    date: session.date
                )
            }
            return sets.isEmpty ? nil : sets
        }
        return RecoveryWeekEngine.suggestion(for: records)
    }

    static func workoutReviews(sessions: [WorkoutSession]) -> [WorkoutCoachReview] {
        let saved = sessions.filter { $0.sets.contains(where: validSet) }
        let groups = Dictionary(grouping: saved) { workoutKey($0.name) }
        return groups.compactMap { key, history -> WorkoutCoachReview? in
            let ordered = history.sorted {
                $0.date == $1.date ? $0.id.uuidString < $1.id.uuidString : $0.date < $1.date
            }
            guard let last = ordered.last else { return nil }
            let sets = last.sets.filter(validSet).sorted { $0.orderIndex < $1.orderIndex }
            var seen = Set<UUID>()
            let advice = sets.compactMap { set -> WorkoutExerciseAdvice? in
                guard seen.insert(set.exercise.id).inserted else { return nil }
                let sameExercise = sets.filter { $0.exercise.id == set.exercise.id }
                let previousWeight = sameExercise.map(\.weight).max() ?? 0
                return WorkoutExerciseAdvice(id: set.exercise.id, name: set.exercise.name,
                                             exercise: set.exercise, previousWeight: previousWeight,
                                             suggestion: suggestion(for: set.exercise, sessions: ordered),
                                             history: ordered.compactMap { session in
                                                 let records = session.sets.filter { $0.exercise.id == set.exercise.id && validSet($0) }
                                                     .sorted { $0.orderIndex < $1.orderIndex }
                                                     .map { SetRecord(reps: $0.reps, weight: $0.weight, date: session.date) }
                                                 return records.isEmpty ? nil : records
                                             })
            }
            let name = last.name.trimmingCharacters(in: .whitespacesAndNewlines)
            return WorkoutCoachReview(id: key, name: name.isEmpty ? "Workout" : name,
                                      lastDate: last.date, duration: last.duration, sessionCount: ordered.count,
                                      setCount: sets.count,
                                      volume: sets.reduce(0) { $0 + Double($1.reps) * $1.weight }, advice: advice)
        }.sorted { $0.lastDate == $1.lastDate ? $0.id < $1.id : $0.lastDate > $1.lastDate }
    }

    static func templatesAwaitingReview(_ templates: [WorkoutTemplate], reviews: [WorkoutCoachReview]) -> [WorkoutTemplate] {
        let reviewed = Set(reviews.map(\.id))
        return templates.filter { !reviewed.contains(workoutKey($0.name)) }
    }

    private static func validSet(_ set: WorkoutSet) -> Bool {
        set.reps > 0 && set.weight >= 0 && set.weight.isFinite
    }
}
