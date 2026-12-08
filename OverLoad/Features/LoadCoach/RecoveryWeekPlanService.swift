import Foundation
import SwiftData

enum RecoveryWeekPlanService {
    static func preview(
        for suggestion: RecoveryWeekSuggestion,
        startDate: Date,
        calendar: Calendar = Calendar(identifier: .iso8601)
    ) -> RecoveryWeekPlanDraft {
        let normalizedStart = calendar.startOfDay(for: startDate)
        let endDate = calendar.date(byAdding: .day, value: 7, to: normalizedStart) ?? normalizedStart
        let exercises = suggestion.exercises.map { exercise in
            RecoveryWeekExerciseDraft(
                id: exercise.id,
                exerciseName: exercise.exerciseName,
                recommendedWeight: reducedWeight(from: exercise.currentWeight),
                targetReps: exercise.targetReps,
                setCount: max(1, exercise.currentSetCount - 1)
            )
        }

        return RecoveryWeekPlanDraft(
            sourceWeekStart: suggestion.weekStart,
            startDate: normalizedStart,
            endDate: endDate,
            exercises: exercises
        )
    }

    @MainActor
    static func accept(
        _ draft: RecoveryWeekPlanDraft,
        exercisesByID: [UUID: Exercise],
        in context: ModelContext,
        at date: Date = .now
    ) throws -> RecoveryWeekPlan {
        let plan = RecoveryWeekPlan(
            sourceWeekStart: draft.sourceWeekStart,
            startDate: draft.startDate,
            endDate: draft.endDate,
            createdAt: date,
            confirmedAt: date
        )
        context.insert(plan)

        for exerciseDraft in draft.exercises {
            guard let exercise = exercisesByID[exerciseDraft.id] else { continue }
            plan.exercises.append(
                RecoveryWeekExercise(
                    exercise: exercise,
                    recommendedWeight: exerciseDraft.recommendedWeight,
                    targetReps: exerciseDraft.targetReps,
                    setCount: exerciseDraft.setCount
                )
            )
        }

        try context.save()
        return plan
    }

    private static func reducedWeight(from weight: Double) -> Double {
        let reduced = weight * (1 - LoadCoachConfig.deloadFraction)
        return max(0, (reduced / LoadCoachConfig.roundingIncrement).rounded() * LoadCoachConfig.roundingIncrement)
    }
}
