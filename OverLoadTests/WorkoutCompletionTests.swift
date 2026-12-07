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
    @Test func finishingHundredRepSetIgnoresLateFieldUpdates() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let exercise = try #require(context.fetch(FetchDescriptor<Exercise>()).first)
        let model = WorkoutViewModel()
        model.start()
        model.add(exercise)
        var set = DraftSet(reps: 100, weight: 100)
        set.toggleCompletion()
        model.exercises[0].sets = [set]
        model.finish(context: context)
        #expect(!model.isActive)
        #expect(model.exercises.isEmpty)
        // Simulate a text field delivering its final update after Finish cleared the draft.
        model.updateSet(set, exerciseID: exercise.id)
        #expect(model.draftSet(id: set.id, exerciseID: exercise.id) == nil)
        let sessions = try context.fetch(FetchDescriptor<WorkoutSession>())
        #expect(sessions.count == 1)
        #expect(sessions.first?.sets.first?.reps == 100)
        #expect(sessions.first?.sets.first?.weight == 100)
        #expect(LoadCoachViewModel.workoutReviews(sessions: sessions).first?.advice.first?.suggestion.reps == 8)
    }

    @Test func deletedRowsCannotEditShiftedRowsOrNewWorkouts() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let exercise = try #require(container.mainContext.fetch(FetchDescriptor<Exercise>()).first)
        let model = WorkoutViewModel()
        model.start()
        model.add(exercise)
        let removed = DraftSet(reps: 100, weight: 95)
        let remaining = DraftSet(reps: 8, weight: 100)
        model.exercises[0].sets = [removed, remaining]
        model.removeSets(ids: [removed.id], exerciseID: exercise.id)
        model.updateSet(removed, exerciseID: exercise.id)
        #expect(model.exercises[0].sets.map(\.id) == [remaining.id])
        model.cancel()
        model.start()
        model.add(exercise)
        model.exercises[0].sets = [remaining]
        model.updateSet(removed, exerciseID: exercise.id)
        #expect(model.exercises[0].sets.map(\.id) == [remaining.id])
        #expect(model.exercises[0].sets[0].reps == 8)
    }

    @Test func doneAcceptsPreviewAndPreservesPartialEntry() {
        var set = DraftSet()
        set.repsText = ""
        set.weightText = ""
        set.complete(using: SetDefaults(reps: 8, weight: 95))
        #expect(set.isCompleted && set.reps == 8 && set.weight == 95)
        set.complete(using: SetDefaults(reps: 12, weight: 100))
        #expect(!set.isCompleted)
        set.repsText = "10"
        set.weightText = ""
        set.complete(using: SetDefaults(reps: 8, weight: 105))
        #expect(set.isCompleted && set.reps == 10 && set.weight == 105)
    }

    @Test func doneUsesLatestEarlierCompletedSetAndConvertsKilograms() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let exercise = try #require(container.mainContext.fetch(FetchDescriptor<Exercise>()).first)
        let model = WorkoutViewModel()
        model.start()
        model.add(exercise)
        var first = DraftSet(reps: 11, weight: 135)
        first.toggleCompletion()
        var second = DraftSet()
        second.repsText = ""
        second.weightText = ""
        second.changeUnit(to: .kilograms)
        model.exercises[0].sets = [first, second]
        second.complete(using: model.defaults(for: second.id, exerciseID: exercise.id))
        #expect(second.isCompleted && second.reps == 11)
        #expect(abs(second.weight - 135) < 0.000001)
        model.updateSet(second, exerciseID: exercise.id)
        #expect(model.completedSetCount == 2)
    }

    @Test func doneNeverOverridesInvalidTypedValuesOrCopiesUncheckedSets() throws {
        var invalid = DraftSet()
        invalid.repsText = "bad"
        invalid.weightText = ""
        #expect(!invalid.canComplete(using: SetDefaults(reps: 8, weight: 100)))
        invalid.complete(using: SetDefaults(reps: 8, weight: 100))
        #expect(!invalid.isCompleted && invalid.repsText == "bad" && invalid.weightText.isEmpty)
        let container = try AppPersistence.makeContainer(inMemory: true)
        let exercise = try #require(container.mainContext.fetch(FetchDescriptor<Exercise>()).first)
        let model = WorkoutViewModel()
        model.start()
        model.add(exercise)
        let unchecked = DraftSet(reps: 100, weight: 500)
        var blank = DraftSet()
        blank.targetReps = 8
        blank.previousWeight = 95
        blank.repsText = ""
        blank.weightText = ""
        model.exercises[0].sets = [unchecked, blank]
        let defaults = model.defaults(for: blank.id, exerciseID: exercise.id)
        #expect(defaults.reps == 8 && defaults.weight == 95)
    }

}
