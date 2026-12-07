import Foundation
import SwiftData

@Model final class LoadCoachPlan {
    @Attribute(.unique) var id: UUID
    var workoutName: String
    var createdAt: Date
    var acceptedAt: Date
    var exercise: Exercise
    @Relationship(deleteRule: .cascade)
    var weeks: [LoadCoachPlanWeek] = []

    init(id: UUID = UUID(), workoutName: String, exercise: Exercise,
         createdAt: Date = .now, acceptedAt: Date = .now) {
        self.id = id
        self.workoutName = workoutName
        self.exercise = exercise
        self.createdAt = createdAt
        self.acceptedAt = acceptedAt
    }

    var orderedWeeks: [LoadCoachPlanWeek] {
        weeks.sorted { $0.weekNumber < $1.weekNumber }
    }
}

@Model final class LoadCoachPlanWeek {
    @Attribute(.unique) var id: UUID
    var weekNumber: Int
    var recommendedWeight: Double
    var targetReps: Int
    var setCount: Int
    var plan: LoadCoachPlan?

    init(id: UUID = UUID(), weekNumber: Int, recommendedWeight: Double,
         targetReps: Int, setCount: Int, plan: LoadCoachPlan? = nil) {
        self.id = id
        self.weekNumber = weekNumber
        self.recommendedWeight = recommendedWeight
        self.targetReps = targetReps
        self.setCount = setCount
        self.plan = plan
    }
}

struct LoadCoachPlanWeekDraft: Identifiable {
    let id = UUID()
    let weekNumber: Int
    let recommendedWeight: Double
    let targetReps: Int
    let setCount: Int
}

struct LoadCoachPlanDraft: Identifiable {
    let id = UUID()
    let workoutName: String
    let exercise: Exercise
    let exerciseName: String
    let explanation: String
    let weeks: [LoadCoachPlanWeekDraft]
}
