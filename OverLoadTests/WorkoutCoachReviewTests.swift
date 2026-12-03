import Foundation
import SwiftData
import Testing
@testable import OverLoad

@MainActor struct WorkoutCoachReviewTests {
    private func log(_ name: String, date: Double, exercises: [(Exercise, Int, Double)], in context: ModelContext) throws -> WorkoutSession {
        let session = WorkoutSession(date: Date(timeIntervalSince1970: date), name: name, duration: 1800)
        context.insert(session)
        for (exercise, reps, weight) in exercises {
            for _ in 0..<3 {
                session.sets.append(WorkoutSet(exercise: exercise, reps: reps, weight: weight, orderIndex: session.sets.count))
            }
        }
        try context.save()
        return session
    }

    @Test func reviewsAreWorkoutSpecificAndLatestFirst() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let bench = try #require(context.fetch(FetchDescriptor<Exercise>()).first { $0.name == "Bench Press" })
        let first = try log("Pull", date: 1000, exercises: [(bench, 10, 100)], in: context)
        let last = try log(" pull ", date: 2000, exercises: [(bench, 12, 100)], in: context)
        let other = try log("Push", date: 3000, exercises: [(bench, 6, 150)], in: context)
        let reviews = LoadCoachViewModel.workoutReviews(sessions: [other, last, first])
        #expect(reviews.count == 2)
        #expect(reviews[0].name == "Push")
        let pull = try #require(reviews.first { $0.id == "pull" })
        #expect(pull.sessionCount == 2)
        #expect(pull.setCount == 3)
        #expect(pull.volume == 3600)
        #expect(pull.duration == 1800)
        #expect(pull.advice[0].suggestion.status == .progress)
        #expect(pull.advice[0].suggestion.weight == 105)
        #expect(pull.advice[0].action.contains("Add 5 lb"))
        #expect(LoadCoachViewModel.suggestion(for: bench, workoutName: "Pull", sessions: [first, last, other]).weight == 105)
    }

    @Test func mixedWorkoutSummaryDoesNotDeloadEveryExercise() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        let bench = try #require(exercises.first { $0.name == "Bench Press" })
        let squat = try #require(exercises.first { $0.name == "Squat" })
        let press = try #require(exercises.first { $0.name == "Overhead Press" })
        let row = try #require(exercises.first { $0.name == "Barbell Row" })
        var sessions: [WorkoutSession] = []
        for index in 0..<4 {
            var inputs = [(bench, 9 + index, 100.0), (squat, 8 + index, 185.0), (press, 10, 65.0)]
            if index > 0 { inputs.append((row, 10, 135)) }
            sessions.append(try log("Full Body", date: Double(index + 1) * 1000, exercises: inputs, in: context))
        }
        let review = try #require(LoadCoachViewModel.workoutReviews(sessions: sessions).first)
        #expect(review.advice.count == 4)
        #expect(review.summary.contains("lighter targets below for Overhead Press"))
        #expect(review.summary.contains("add weight on Bench Press"))
        #expect(review.summary.contains("Keep Barbell Row steady"))
        #expect(review.priorityAdvice[0].id == press.id)
        #expect(review.priorityAdvice[0].action.contains("Reduce by 5 lb"))
        #expect(review.advice.first { $0.id == squat.id }?.action.contains("Keep 185 lb") == true)
        #expect(sessions.count == 4)
        let loggedBench = try #require(sessions.last).sets.filter { $0.exercise.id == bench.id }
        #expect(loggedBench.count == 3)
        #expect(loggedBench.allSatisfy { $0.weight == 100 })
    }

    @Test func noHistoryAndSkippedExercisesDoNotCreateFalseAdvice() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        let bench = try #require(exercises.first { $0.name == "Bench Press" })
        let row = try #require(exercises.first { $0.name == "Barbell Row" })
        #expect(LoadCoachViewModel.workoutReviews(sessions: []).isEmpty)
        let template = WorkoutTemplate(name: "Pull")
        context.insert(template)
        template.exercises.append(WorkoutTemplateExercise(exercise: row, orderIndex: 0))
        #expect(LoadCoachViewModel.templatesAwaitingReview([template], reviews: []).count == 1)
        let first = try log("Pull", date: 1000, exercises: [(bench, 10, 100), (row, 10, 95)], in: context)
        let last = try log("Pull", date: 2000, exercises: [(bench, 11, 100)], in: context)
        let review = try #require(LoadCoachViewModel.workoutReviews(sessions: [first, last]).first)
        #expect(review.advice.map(\.id) == [bench.id])
        #expect(review.headline == "Stay steady and build reps")
        #expect(LoadCoachViewModel.templatesAwaitingReview([template], reviews: [review]).isEmpty)
    }

    @Test func invalidAndEmptySavedSessionsAreIgnored() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let exercise = try #require(context.fetch(FetchDescriptor<Exercise>()).first)
        let empty = WorkoutSession(name: "Empty")
        context.insert(empty)
        let invalid = try log("Invalid", date: 1000, exercises: [(exercise, 0, 100)], in: context)
        #expect(LoadCoachViewModel.workoutReviews(sessions: [empty, invalid]).isEmpty)
    }
    @Test func templatePreviousValuesMatchTheReviewedWorkout() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let bench = try #require(context.fetch(FetchDescriptor<Exercise>()).first { $0.name == "Bench Press" })
        let pull = try log("Pull", date: 1000, exercises: [(bench, 10, 100)], in: context)
        let push = try log("Push", date: 2000, exercises: [(bench, 6, 150)], in: context)
        let template = WorkoutTemplate(name: "Pull")
        context.insert(template)
        template.exercises.append(WorkoutTemplateExercise(exercise: bench, orderIndex: 0))
        let model = WorkoutViewModel()
        model.start(template: template, sessions: [pull, push])
        #expect(model.exercises[0].sets[0].previousWeight == 100)
        #expect(model.exercises[0].sets[0].previousReps == 10)
        template.name = "New routine"
        model.start(template: template, sessions: [pull, push])
        #expect(model.exercises[0].sets[0].previous == nil)
    }

}
