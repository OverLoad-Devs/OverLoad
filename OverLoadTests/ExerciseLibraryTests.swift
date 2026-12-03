import Foundation
import SwiftData
import Testing
@testable import OverLoad

@MainActor struct ExerciseLibraryTests {
    @Test func catalogCoversEquipmentAndMusclesWithoutDuplicateNames() {
        let definitions = ExerciseLibrary.definitions
        #expect(definitions.count >= 80)
        #expect(Set(definitions.map { $0.name.lowercased() }).count == definitions.count)
        #expect(Set(definitions.map(\.equipment)) == Set(ExerciseEquipment.allCases))
        #expect(Set(definitions.map(\.primary)) == Set(MuscleGroup.allCases))
    }

    @Test func upgradeAddsMissingExercisesWithoutReplacingSavedReferences() throws {
        let schema = AppPersistence.schema
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = container.mainContext
        let bench = Exercise(name: "bench press", primary: .chest)
        let custom = Exercise(name: "My Custom Exercise", primary: .back)
        let originalID = bench.id
        context.insert(bench)
        context.insert(custom)
        let session = WorkoutSession()
        context.insert(session)
        session.sets.append(WorkoutSet(exercise: bench, reps: 10, weight: 100, orderIndex: 0))
        let template = WorkoutTemplate(name: "Existing routine")
        context.insert(template)
        template.exercises.append(WorkoutTemplateExercise(exercise: bench, orderIndex: 0))
        try context.save()
        try ExerciseLibrary.seedMissing(in: context)
        try ExerciseLibrary.seedMissing(in: context)
        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        #expect(exercises.count == ExerciseLibrary.definitions.count + 1)
        #expect(exercises.filter { $0.name.lowercased() == "bench press" }.count == 1)
        #expect(session.sets[0].exercise.id == originalID)
        #expect(template.exercises[0].exercise.id == originalID)
        #expect(bench.name == "bench press")
        #expect(exercises.contains { $0.id == custom.id })
        #expect(exercises.contains { $0.name == "Leg Extension" })
    }

    @Test func equipmentFilterCombinesWithMuscleAndNameSearch() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let exercises = try container.mainContext.fetch(FetchDescriptor<Exercise>())
        let machines = WorkoutViewModel.matchingExercises(exercises, search: "", equipment: .machine)
        #expect(machines.contains { $0.name == "Hack Squat" })
        #expect(machines.contains { $0.name == "Leg Extension" })
        #expect(machines.allSatisfy { ExerciseLibrary.equipment(for: $0.name) == .machine })
        let chest = WorkoutViewModel.matchingExercises(exercises, search: "chest", equipment: .machine)
        #expect(chest.contains { $0.name == "Pec Deck" })
        #expect(!chest.contains { $0.name == "Dumbbell Bench Press" })
        #expect(!WorkoutViewModel.matchingExercises(exercises, search: "cables").isEmpty)
        #expect(WorkoutViewModel.matchingExercises(exercises, search: "Leg Extension", equipment: .dumbbell).isEmpty)
    }

    @Test func machineSetSavesAndFeedsLoadCoach() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let exercise = try #require(context.fetch(FetchDescriptor<Exercise>()).first { $0.name == "Leg Extension" })
        let model = WorkoutViewModel()
        model.start()
        model.add(exercise)
        model.addSet(to: exercise.id, suggestion: Suggestion(weight: 70, reps: 10, status: .hold, reason: "Test"))
        model.exercises[0].sets[0].toggleCompletion()
        model.finish(context: context)
        let session = try #require(context.fetch(FetchDescriptor<WorkoutSession>()).first)
        #expect(session.sets[0].exercise.id == exercise.id)
        #expect(session.sets[0].weight == 70)
        #expect(LoadCoachViewModel.suggestion(for: exercise, sessions: [session]).reps == 11)
    }
}
