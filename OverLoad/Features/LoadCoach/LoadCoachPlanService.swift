import Foundation
import SwiftData

enum LoadCoachPlanService {
    static func preview(for advice: WorkoutExerciseAdvice, workoutName: String) -> LoadCoachPlanDraft? {
        guard advice.suggestion.status == .plateau,
              let lastSession = advice.history.last,
              !lastSession.isEmpty else {
            return nil
        }

        let weekOneReps = min(
            max(advice.suggestion.reps, LoadCoachConfig.repRange.lowerBound),
            LoadCoachConfig.repRange.upperBound
        )
        let weekTwoReps = min(weekOneReps + 1, LoadCoachConfig.repRange.upperBound)
        let weeks = [
            LoadCoachPlanWeekDraft(
                weekNumber: 1,
                recommendedWeight: advice.suggestion.weight,
                targetReps: weekOneReps,
                setCount: lastSession.count
            ),
            LoadCoachPlanWeekDraft(
                weekNumber: 2,
                recommendedWeight: advice.suggestion.weight,
                targetReps: weekTwoReps,
                setCount: lastSession.count
            )
        ]

        return LoadCoachPlanDraft(
            workoutName: workoutName,
            exercise: advice.exercise,
            exerciseName: advice.name,
            explanation: advice.observation,
            weeks: weeks
        )
    }

    @MainActor
    static func accept(_ draft: LoadCoachPlanDraft, in context: ModelContext,
                       at date: Date = .now) throws -> LoadCoachPlan {
        let plan = LoadCoachPlan(
            workoutName: draft.workoutName,
            exercise: draft.exercise,
            createdAt: date,
            acceptedAt: date
        )
        context.insert(plan)

        for week in draft.weeks {
            plan.weeks.append(
                LoadCoachPlanWeek(
                    weekNumber: week.weekNumber,
                    recommendedWeight: week.recommendedWeight,
                    targetReps: week.targetReps,
                    setCount: week.setCount
                )
            )
        }

        try context.save()
        return plan
    }

}
