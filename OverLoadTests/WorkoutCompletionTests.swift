import Foundation
import SwiftData
import Testing
@testable import OverLoad

@MainActor struct WorkoutCompletionTests {
    @Test func invalidSetsCannotCompleteAndEditingRequiresRechecking() {
        var set = DraftSet(reps: 8, weight: 95)
        set.repsText = ""
        set.toggleCompletion()
        #expect(!set.isCompleted)
        set.reps = 8
        set.toggleCompletion()
        #expect(set.isCompleted)
        set.weight = 100
        #expect(!set.isCompleted)
        set.toggleCompletion()
        #expect(set.isCompleted)
        set.reps = 9
        #expect(!set.isCompleted)
        set.toggleCompletion()
        set.toggleCompletion()
        #expect(!set.isCompleted)
    }

    @Test func previousValuesAreExplicitlyCopiedWithoutCompleting() {
        var set = DraftSet()
        #expect(!set.canUsePrevious)
        set.previousReps = 12
        set.previousWeight = 105
        #expect(set.canUsePrevious)
        set.usePrevious()
        #expect(set.reps == 12)
        #expect(set.weight == 105)
        #expect(!set.isCompleted)
        set.toggleCompletion()
        set.usePrevious()
        #expect(!set.isCompleted)
    }

    @Test func onlyCheckedSetsEnterHistoryAndCoach() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let exercise = try #require(context.fetch(FetchDescriptor<Exercise>()).first)
        let model = WorkoutViewModel()
        model.start()
        model.add(exercise)
        model.addSet(to: exercise.id, suggestion: Suggestion(weight: 100, reps: 10, status: .hold, reason: "Test"))
        model.addSet(to: exercise.id, suggestion: Suggestion(weight: 100, reps: 10, status: .hold, reason: "Test"))
        #expect(!model.canSave)
        model.exercises[0].sets[0].toggleCompletion()
        // The second set has valid numbers but was never performed.
        #expect(model.completedSetCount == 1)
        #expect(model.completedVolume == 1000)
        #expect(model.hasPendingSets)
        #expect(model.canSave)
        model.finish(context: context)
        let session = try #require(context.fetch(FetchDescriptor<WorkoutSession>()).first)
        #expect(session.sets.count == 1)
        #expect(session.sets[0].orderIndex == 0)
        #expect(model.lastSavedSummary?.setCount == 1)
        #expect(model.lastSavedSummary?.volume == 1000)
        #expect(LoadCoachViewModel.suggestion(for: exercise, sessions: [session]).reps == 11)
    }

    @Test func removingCompletedRowsUpdatesProgressAndBlocksEmptySave() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let exercise = try #require(container.mainContext.fetch(FetchDescriptor<Exercise>()).first)
        let model = WorkoutViewModel()
        model.start()
        model.add(exercise)
        model.addSet(to: exercise.id, suggestion: Suggestion(weight: 0, reps: 8, status: .hold, reason: "Test"))
        model.exercises[0].sets[0].toggleCompletion()
        #expect(model.completedSetCount == 1)
        #expect(model.canSave)
        model.exercises[0].sets.removeFirst()
        #expect(model.completedSetCount == 0)
        #expect(model.completedVolume == 0)
        #expect(!model.canSave)
        model.finish(context: container.mainContext)
        #expect(model.errorMessage != nil)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<WorkoutSession>()) == 0)
    }
}
