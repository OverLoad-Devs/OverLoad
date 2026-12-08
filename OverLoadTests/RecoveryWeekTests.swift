import Foundation
import SwiftData
import Testing
@testable import OverLoad

@MainActor
struct RecoveryWeekTests {
    private let calendar = Calendar(identifier: .iso8601)

    private func date(_ day: Int, hour: Int = 10) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour)) ?? .now
    }

    private func startOfDay(_ day: Int) -> Date {
        calendar.startOfDay(for: date(day))
    }

    private func record(
        exerciseID: UUID,
        name: String,
        reps: Int,
        targetReps: Int = 10,
        weight: Double = 135,
        day: Int
    ) -> RecoverySetRecord {
        RecoverySetRecord(
            exerciseID: exerciseID,
            exerciseName: name,
            reps: reps,
            targetReps: targetReps,
            weight: weight,
            date: date(day)
        )
    }

    @Test func twoExercisesMissingTargetsInOneWeekTriggerRecovery() throws {
        let benchID = UUID()
        let rowID = UUID()
        let suggestion = try #require(
            RecoveryWeekEngine.suggestion(for: [
                [record(exerciseID: benchID, name: "Bench Press", reps: 8, day: 7)],
                [record(exerciseID: rowID, name: "Barbell Row", reps: 7, day: 8)]
            ], calendar: calendar)
        )

        #expect(suggestion.exercises.count == 2)
        #expect(suggestion.weekStart == startOfDay(7))
        #expect(suggestion.exercises.map(\.exerciseName) == ["Barbell Row", "Bench Press"])
    }

    @Test func oneExerciseMissingTargetDoesNotTriggerRecovery() {
        let suggestion = RecoveryWeekEngine.suggestion(for: [
            [record(exerciseID: UUID(), name: "Bench Press", reps: 8, day: 7)]
        ], calendar: calendar)

        #expect(suggestion == nil)
    }

    @Test func missesInDifferentWeeksDoNotTriggerRecovery() {
        let suggestion = RecoveryWeekEngine.suggestion(for: [
            [record(exerciseID: UUID(), name: "Bench Press", reps: 8, day: 7)],
            [record(exerciseID: UUID(), name: "Barbell Row", reps: 8, day: 14)]
        ], calendar: calendar)

        #expect(suggestion == nil)
    }

    @Test func recoveryPreviewReducesWeightAndSetsForSevenDays() throws {
        let suggestion = RecoveryWeekSuggestion(
            weekStart: date(7),
            weekEnd: date(14),
            exercises: [
                RecoveryExerciseSuggestion(
                    id: UUID(),
                    exerciseName: "Bench Press",
                    currentWeight: 135,
                    currentSetCount: 3,
                    targetReps: 10,
                    missedReps: 8
                ),
                RecoveryExerciseSuggestion(
                    id: UUID(),
                    exerciseName: "Barbell Row",
                    currentWeight: 100,
                    currentSetCount: 4,
                    targetReps: 10,
                    missedReps: 7
                )
            ]
        )
        let draft = RecoveryWeekPlanService.preview(
            for: suggestion,
            startDate: date(21),
            calendar: calendar
        )

        #expect(draft.startDate == startOfDay(21))
        #expect(draft.endDate == startOfDay(28))
        #expect(draft.exercises.map(\.recommendedWeight) == [120, 90])
        #expect(draft.exercises.map(\.setCount) == [2, 3])
        #expect(draft.exercises.map(\.targetReps) == [10, 10])
    }

    @Test func acceptingRecoveryWeekPersistsPlanWithoutChangingHistory() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let bench = try #require(
            context.fetch(FetchDescriptor<Exercise>()).first { $0.name == "Bench Press" }
        )
        let row = try #require(
            context.fetch(FetchDescriptor<Exercise>()).first { $0.name == "Barbell Row" }
        )
        let session = WorkoutSession(name: "Push")
        context.insert(session)
        session.sets.append(
            WorkoutSet(exercise: bench, reps: 8, weight: 135, orderIndex: 0, targetReps: 10)
        )
        try context.save()

        let suggestion = RecoveryWeekSuggestion(
            weekStart: date(7),
            weekEnd: date(14),
            exercises: [
                RecoveryExerciseSuggestion(
                    id: bench.id,
                    exerciseName: bench.name,
                    currentWeight: 135,
                    currentSetCount: 3,
                    targetReps: 10,
                    missedReps: 8
                ),
                RecoveryExerciseSuggestion(
                    id: row.id,
                    exerciseName: row.name,
                    currentWeight: 100,
                    currentSetCount: 3,
                    targetReps: 10,
                    missedReps: 8
                )
            ]
        )
        let draft = RecoveryWeekPlanService.preview(
            for: suggestion,
            startDate: date(21),
            calendar: calendar
        )
        let plan = try RecoveryWeekPlanService.accept(
            draft,
            exercisesByID: [bench.id: bench, row.id: row],
            in: context,
            at: date(6)
        )

        #expect(plan.orderedExercises.count == 2)
        #expect(plan.startDate == startOfDay(21))
        #expect(plan.endDate == startOfDay(28))
        #expect(plan.orderedExercises.map(\.recommendedWeight) == [90, 120])
        #expect(try context.fetchCount(FetchDescriptor<WorkoutSession>()) == 1)
        #expect(session.sets[0].reps == 8)
        #expect(session.sets[0].targetReps == 10)
    }

    @Test func missingTargetMetadataIsIgnored() {
        let suggestion = RecoveryWeekEngine.suggestion(for: [
            [RecoverySetRecord(
                exerciseID: UUID(),
                exerciseName: "Bench Press",
                reps: 5,
                targetReps: 0,
                weight: 135,
                date: date(7)
            )],
            [RecoverySetRecord(
                exerciseID: UUID(),
                exerciseName: "Barbell Row",
                reps: 5,
                targetReps: 0,
                weight: 100,
                date: date(8)
            )]
        ], calendar: calendar)

        #expect(suggestion == nil)
    }

    @Test func templateTargetRepsAreSnapshottedWhenWorkoutIsSaved() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let exercise = try #require(
            context.fetch(FetchDescriptor<Exercise>()).first { $0.name == "Bench Press" }
        )
        let template = WorkoutTemplate(name: "Recovery Test")
        context.insert(template)
        template.exercises.append(
            WorkoutTemplateExercise(exercise: exercise, setCount: 1, targetReps: 10, orderIndex: 0)
        )
        try context.save()

        let model = WorkoutViewModel()
        model.start(template: template, sessions: [], at: date(7))
        model.exercises[0].sets[0].reps = 8
        model.exercises[0].sets[0].weight = 135
        model.exercises[0].sets[0].toggleCompletion()
        model.finish(context: context, at: date(7, hour: 11))

        let session = try #require(context.fetch(FetchDescriptor<WorkoutSession>()).first)
        #expect(session.sets.first?.reps == 8)
        #expect(session.sets.first?.targetReps == 10)
    }
}
