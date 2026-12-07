import Foundation
import SwiftData
import Testing
@testable import OverLoad

@MainActor
struct LoadCoachPlanTests {
    private func plateauAdvice(for exercise: Exercise) -> WorkoutExerciseAdvice {
        let history = [
            (0..<3).map { _ in SetRecord(reps: 10, weight: 135, date: .now) },
            (0..<3).map { _ in SetRecord(reps: 10, weight: 135, date: .now) },
            (0..<3).map { _ in SetRecord(reps: 10, weight: 135, date: .now) }
        ]
        return WorkoutExerciseAdvice(
            id: exercise.id,
            name: exercise.name,
            exercise: exercise,
            previousWeight: 135,
            suggestion: Suggestion(
                weight: 135,
                reps: 11,
                status: .plateau,
                reason: "Best set volume has not increased over three sessions."
            ),
            history: history
        )
    }

    @Test func plateauPreviewCreatesTwoWeeksWithoutSaving() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let exercise = try #require(
            container.mainContext.fetch(FetchDescriptor<Exercise>()).first { $0.name == "Bench Press" }
        )
        let advice = plateauAdvice(for: exercise)

        let draft = try #require(
            LoadCoachPlanService.preview(for: advice, workoutName: "Push")
        )

        #expect(draft.workoutName == "Push")
        #expect(draft.exercise.id == exercise.id)
        #expect(draft.weeks.count == 2)
        #expect(draft.weeks[0].recommendedWeight == 135)
        #expect(draft.weeks[0].targetReps == 11)
        #expect(draft.weeks[0].setCount == 3)
        #expect(draft.weeks[1].recommendedWeight == 135)
        #expect(draft.weeks[1].targetReps == 12)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<LoadCoachPlan>()) == 0)
    }

    @Test func acceptingPlanPersistsOnlyTheNewPlan() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let exercise = try #require(
            context.fetch(FetchDescriptor<Exercise>()).first { $0.name == "Bench Press" }
        )
        let session = WorkoutSession(name: "Push")
        context.insert(session)
        session.sets.append(WorkoutSet(exercise: exercise, reps: 10, weight: 135, orderIndex: 0))
        let template = WorkoutTemplate(name: "Push")
        context.insert(template)
        template.exercises.append(WorkoutTemplateExercise(exercise: exercise, orderIndex: 0))
        try context.save()

        let advice = plateauAdvice(for: exercise)
        let draft = try #require(
            LoadCoachPlanService.preview(for: advice, workoutName: "Push")
        )
        let plan = try LoadCoachPlanService.accept(draft, in: context)

        #expect(plan.workoutName == "Push")
        #expect(plan.exercise.id == exercise.id)
        #expect(plan.orderedWeeks.map(\.recommendedWeight) == [135, 135])
        #expect(plan.orderedWeeks.map(\.targetReps) == [11, 12])
        #expect(try context.fetchCount(FetchDescriptor<WorkoutSession>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<WorkoutTemplate>()) == 1)
        #expect(session.sets[0].weight == 135)
        #expect(template.orderedExercises[0].targetReps == 8)
    }

    @Test func nonPlateauAdviceDoesNotCreateAPlan() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let exercise = try #require(container.mainContext.fetch(FetchDescriptor<Exercise>()).first)
        let advice = WorkoutExerciseAdvice(
            id: exercise.id,
            name: exercise.name,
            exercise: exercise,
            previousWeight: 100,
            suggestion: Suggestion(weight: 105, reps: 8, status: .progress, reason: "Progress"),
            history: []
        )

        #expect(LoadCoachPlanService.preview(for: advice, workoutName: "Workout") == nil)
    }
}
