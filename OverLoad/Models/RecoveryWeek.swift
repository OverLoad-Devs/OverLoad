import Foundation
import SwiftData

@Model final class RecoveryWeekPlan {
    @Attribute(.unique) var id: UUID
    var sourceWeekStart: Date
    var startDate: Date
    var endDate: Date
    var createdAt: Date
    var confirmedAt: Date

    @Relationship(deleteRule: .cascade)
    var exercises: [RecoveryWeekExercise] = []

    init(
        id: UUID = UUID(),
        sourceWeekStart: Date,
        startDate: Date,
        endDate: Date,
        createdAt: Date = .now,
        confirmedAt: Date = .now
    ) {
        self.id = id
        self.sourceWeekStart = sourceWeekStart
        self.startDate = startDate
        self.endDate = endDate
        self.createdAt = createdAt
        self.confirmedAt = confirmedAt
    }

    var orderedExercises: [RecoveryWeekExercise] {
        exercises.sorted { $0.exercise.name < $1.exercise.name }
    }
}

@Model final class RecoveryWeekExercise {
    @Attribute(.unique) var id: UUID
    var exercise: Exercise
    var recommendedWeight: Double
    var targetReps: Int
    var setCount: Int
    var plan: RecoveryWeekPlan?

    init(
        id: UUID = UUID(),
        exercise: Exercise,
        recommendedWeight: Double,
        targetReps: Int,
        setCount: Int,
        plan: RecoveryWeekPlan? = nil
    ) {
        self.id = id
        self.exercise = exercise
        self.recommendedWeight = recommendedWeight
        self.targetReps = targetReps
        self.setCount = setCount
        self.plan = plan
    }
}

struct RecoveryWeekExerciseDraft: Identifiable {
    let id: UUID
    let exerciseName: String
    let recommendedWeight: Double
    let targetReps: Int
    let setCount: Int
}

struct RecoveryWeekPlanDraft: Identifiable {
    let id = UUID()
    let sourceWeekStart: Date
    let startDate: Date
    let endDate: Date
    let exercises: [RecoveryWeekExerciseDraft]
}
