import Foundation
import SwiftData
import Testing
@testable import OverLoad

@MainActor struct TrainingPathPersistenceTests {
    private let start = Date(timeIntervalSince1970: 1_700_000_000)
    private let day: TimeInterval = 86_400
    // Muscle goal at level 1: 2 sets × 10 reps. A leg press is available, so the squat ladder starts there.
    private let profile = ProfileInput(goal: .muscle, experience: .beginner, daysPerWeek: 3,
                                       equipment: TrainingPathEngineTests.fullGym, focus: .balanced,
                                       trainingDays: [2, 4, 6])

    @discardableResult
    private func log(_ name: String, reps: Int, onDay offset: Double, context: ModelContext) throws -> WorkoutSession {
        let exercise = try #require(context.fetch(FetchDescriptor<Exercise>()).first { $0.name == name })
        let session = WorkoutSession(date: start.addingTimeInterval(offset * day))
        context.insert(session)
        for index in 0..<2 {
            session.sets.append(WorkoutSet(exercise: exercise, reps: reps, weight: 100, orderIndex: index))
        }
        try context.save()
        return session
    }

    private func sessions(_ context: ModelContext) throws -> [WorkoutSession] {
        try context.fetch(FetchDescriptor<WorkoutSession>())
    }

    @Test func repeatedSyncProcessesEachSessionOnce() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let repository = TrainingProgressRepository(context: context)
        try repository.createPath(profile, now: start)
        try log("Leg Press", reps: 10, onDay: 1, context: context)
        for _ in 0..<3 { try repository.sync(sessions: sessions(context), now: start.addingTimeInterval(2 * day)) }
        #expect(try repository.exerciseProgress()["squat"]?.streak == 1)
        #expect(try repository.progress()?.processedSessionIDs.count == 1)
    }

    @Test func sessionsBeforeThePathStartAreIgnored() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let repository = TrainingProgressRepository(context: context)
        try log("Leg Press", reps: 10, onDay: -1, context: context)
        try repository.createPath(profile, now: start)
        try repository.sync(sessions: sessions(context), now: start.addingTimeInterval(day))
        #expect(try repository.exerciseProgress()["squat"] == nil)
    }

    @Test func threeHitsUnlockVariationAndUpdateOwnedTemplates() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let repository = TrainingProgressRepository(context: context)
        try repository.createPath(profile, now: start)
        #expect(try context.fetchCount(FetchDescriptor<WorkoutTemplate>()) == 2)

        try log("Leg Press", reps: 10, onDay: 1, context: context)
        try log("Leg Press", reps: 9, onDay: 2, context: context)   // miss resets the streak
        for offset in [3.0, 4, 5] { try log("Leg Press", reps: 12, onDay: offset, context: context) }
        try repository.sync(sessions: sessions(context), now: start.addingTimeInterval(6 * day))
        try repository.sync(sessions: sessions(context), now: start.addingTimeInterval(6 * day))

        let squat = try #require(repository.exerciseProgress()["squat"])
        #expect(squat.unlockedTier == 1)
        #expect(squat.streak == 0)
        let templates = try context.fetch(FetchDescriptor<WorkoutTemplate>())
        #expect(templates.count == 2)
        let names = templates.flatMap { $0.orderedExercises.map(\.exercise.name) }
        #expect(names.contains("Squat"))
        #expect(!names.contains("Leg Press"))
        #expect(try context.fetchCount(FetchDescriptor<WorkoutSession>()) == 5)
    }

    @Test func highCompletionAdvancesAfterRecoveryWeek() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let repository = TrainingProgressRepository(context: context)
        try repository.createPath(profile, now: start)
        for offset in [0.5, 2, 4, 7, 9, 11, 14, 16, 18, 21, 23, 25] {
            try log("Bench Press", reps: 10, onDay: offset, context: context)
        }
        try repository.sync(sessions: sessions(context), now: start.addingTimeInterval(30 * day))
        #expect(try repository.progress()?.phaseIndex == 0)   // still in recovery week
        try repository.sync(sessions: sessions(context), now: start.addingTimeInterval(36 * day))
        let savedProgress = try repository.progress()
        let progress = try #require(savedProgress)
        #expect(progress.phaseIndex == 1)
        #expect(progress.attempt == 1)
        #expect(progress.lastDecision == .advance)
    }

    @Test func lowCompletionRepeatsPhase() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let repository = TrainingProgressRepository(context: context)
        try repository.createPath(profile, now: start)
        for offset in [0.5, 7, 14, 21] { try log("Bench Press", reps: 10, onDay: offset, context: context) }
        try repository.sync(sessions: sessions(context), now: start.addingTimeInterval(36 * day))
        let savedProgress = try repository.progress()
        let progress = try #require(savedProgress)
        #expect(progress.phaseIndex == 0)
        #expect(progress.attempt == 2)
        #expect(progress.lastDecision == .repeatPhase)
    }

    @Test func changingPlanKeepsUnlocksAndReusesTemplates() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let repository = TrainingProgressRepository(context: context)
        try repository.createPath(profile, now: start)
        for offset in [1.0, 2, 3] { try log("Leg Press", reps: 10, onDay: offset, context: context) }
        try repository.sync(sessions: sessions(context), now: start.addingTimeInterval(4 * day))
        var changed = profile
        changed.goal = .strength
        try repository.createPath(changed, now: start.addingTimeInterval(5 * day))
        #expect(try context.fetchCount(FetchDescriptor<TrainingProfile>()) == 1)
        #expect(try repository.profile()?.goal == .strength)
        #expect(try repository.exerciseProgress()["squat"]?.unlockedTier == 1)
        #expect(try context.fetchCount(FetchDescriptor<WorkoutTemplate>()) == 2)
    }

    @Test func progressPersistsAcrossContainerRecreation() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("workouts.store")
        try autoreleasepool {
            let container = try AppPersistence.makeContainer(storeURL: url)
            defer { withExtendedLifetime(container) {} }
            let context = container.mainContext
            let repository = TrainingProgressRepository(context: context)
            try repository.createPath(profile, now: start)
            try log("Leg Press", reps: 10, onDay: 1, context: context)
            try repository.sync(sessions: sessions(context), now: start.addingTimeInterval(2 * day))
        }
        let container = try AppPersistence.makeContainer(storeURL: url)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let repository = TrainingProgressRepository(context: context)
        #expect(try repository.profile()?.input == profile)
        #expect(try repository.exerciseProgress()["squat"]?.streak == 1)
        try repository.sync(sessions: sessions(context), now: start.addingTimeInterval(3 * day))
        #expect(try repository.exerciseProgress()["squat"]?.streak == 1)
    }

    @Test func setupChoicesAreSavedWithTheProfile() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let repository = TrainingProgressRepository(context: context)
        var choices = profile
        choices.equipment.insert(.treadmill)
        try repository.createPath(choices, now: start)
        let savedProfile = try repository.profile()
        let saved = try #require(savedProfile)
        #expect(saved.trainingDays == [2, 4, 6])
        #expect(Set(saved.gymEquipment ?? []) == choices.equipment)
        #expect(saved.input == choices)
    }

    @Test func profilesFromBeforeSetupStepsReadAsEquivalentChoices() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let repository = TrainingProgressRepository(context: context)
        try repository.createPath(profile, now: start)
        let savedProfile = try repository.profile()
        let legacy = try #require(savedProfile)
        // What an older build saved: coarse categories, a day count and no chosen days.
        legacy.equipment = [.dumbbells, .barbell, .machines]
        legacy.gymEquipment = nil
        legacy.trainingDays = nil
        legacy.daysPerWeek = 4
        try context.save()

        let input = legacy.input
        #expect(input.equipment == TrainingPathEngineTests.fullGym)
        #expect(input.trainingDays == [2, 3, 5, 6])
        let names = TrainingPathService.workouts(for: input, levelIndex: 0, unlockedTiers: [:])
            .flatMap(\.exercises).map(\.exerciseName)
        #expect(names.contains("Bench Press") && names.contains("Leg Press") && names.contains("Lat Pulldown"))
    }

    @Test func equipmentAlternativesDoNotBuildStreaks() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let repository = TrainingProgressRepository(context: context)
        // General goal at level 1: 2 sets × 12 reps, bodyweight only.
        let bodyweight = ProfileInput(goal: .general, experience: .beginner, daysPerWeek: 3, equipment: [],
                                      focus: .balanced, trainingDays: [2, 4, 6])
        try repository.createPath(bodyweight, now: start)
        let templateNames = try context.fetch(FetchDescriptor<WorkoutTemplate>())
            .flatMap { $0.orderedExercises.map(\.exercise.name) }
        #expect(templateNames.contains("Push-up"))
        #expect(templateNames.contains("Bodyweight Squat"))

        for offset in [1.0, 2, 3] {
            try log("Push-up", reps: 12, onDay: offset, context: context)
            try log("Calf Raise", reps: 12, onDay: offset + 0.1, context: context)
        }
        try repository.sync(sessions: sessions(context), now: start.addingTimeInterval(4 * day))
        #expect(try repository.exerciseProgress()["horizontalPush"] == nil)
        #expect(try repository.exerciseProgress()["calves"]?.streak == 3)
    }
}
