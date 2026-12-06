import Foundation
import SwiftData

/// Saves and retrieves Training Path progress, and applies saved workouts to it.
/// Reads `WorkoutSession` history; never modifies sessions, sets or library exercises.
struct TrainingProgressRepository {
    let context: ModelContext

    func profile() throws -> TrainingProfile? {
        try context.fetch(FetchDescriptor<TrainingProfile>()).first
    }

    func progress() throws -> TrainingProgress? {
        try context.fetch(FetchDescriptor<TrainingProgress>()).first
    }

    func exerciseProgress() throws -> [String: ExerciseProgress] {
        let records = try context.fetch(FetchDescriptor<ExerciseProgress>())
        return Dictionary(records.map { ($0.ladderID, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// Starts a path, or restarts it with new inputs. Unlocked variations and the list of
    /// already-processed sessions carry over; position and phase timing reset.
    func createPath(_ input: ProfileInput, now: Date = .now) throws {
        for old in try context.fetch(FetchDescriptor<TrainingProfile>()) { context.delete(old) }
        let profile = TrainingProfile(input: input, createdAt: now)
        context.insert(profile)
        let progress: TrainingProgress
        if let existing = try self.progress() {
            progress = existing
            progress.levelIndex = 0
            progress.phaseIndex = 0
            progress.phaseStart = now
            progress.attempt = 1
            progress.isComplete = false
            progress.lastRate = nil
            progress.lastDecision = nil
            progress.templateSignature = nil
        } else {
            progress = TrainingProgress(phaseStart: now)
            context.insert(progress)
        }
        let unlocked = try exerciseProgress().mapValues { $0.unlockedTier }
        try refreshTemplates(input: input, progress: progress, unlockedTiers: unlocked)
        try context.save()
    }

    /// Applies new saved sessions to streaks (each session once, oldest first), evaluates every
    /// phase that has ended, and refreshes owned templates when the plan changed. Safe to call repeatedly.
    func sync(sessions: [WorkoutSession], now: Date = .now) throws {
        guard let profile = try self.profile(), let progress = try self.progress() else { return }
        let input = profile.input
        let counted = sessions.filter { $0.date >= profile.createdAt && !$0.sets.isEmpty }
            .sorted { $0.date < $1.date }
        let dates = counted.map { $0.date }
        var processed = Set(progress.processedSessionIDs)
        var records = try exerciseProgress()

        for session in counted where !processed.contains(session.id) {
            advancePhases(progress, input: input, sessionDates: dates, through: session.date)
            applyResults(of: session, progress: progress, input: input, records: &records)
            processed.insert(session.id)
            progress.processedSessionIDs.append(session.id)
        }
        advancePhases(progress, input: input, sessionDates: dates, through: now)
        try refreshTemplates(input: input, progress: progress,
                             unlockedTiers: records.mapValues { $0.unlockedTier })
        if context.hasChanges { try context.save() }
    }

    private func advancePhases(_ progress: TrainingProgress, input: ProfileInput,
                               sessionDates: [Date], through date: Date) {
        let path = TrainingPathService.generate(profile: input)
        while !progress.isComplete,
              date >= progress.phaseStart.addingTimeInterval(ProgressionService.blockLength) {
            let rate = ProgressionService.phaseRate(sessionDates: sessionDates, phaseStart: progress.phaseStart,
                                                    daysPerWeek: input.daysPerWeek)
            let decision = ProgressionService.decide(rate: rate, level: progress.levelIndex,
                                                     phase: progress.phaseIndex, path: path)
            progress.lastRate = rate
            progress.lastDecision = decision
            switch decision {
            case .advance:
                if let next = ProgressionService.next(level: progress.levelIndex, phase: progress.phaseIndex, path: path) {
                    progress.levelIndex = next.level
                    progress.phaseIndex = next.phase
                }
                progress.attempt = 1
            case .repeatPhase:
                progress.attempt += 1
            case .pathComplete:
                progress.isComplete = true
            }
            progress.phaseStart = progress.phaseStart.addingTimeInterval(ProgressionService.blockLength)
        }
    }

    private func applyResults(of session: WorkoutSession, progress: TrainingProgress, input: ProfileInput,
                              records: inout [String: ExerciseProgress]) {
        let planned = TrainingPathService.workouts(for: input, levelIndex: progress.levelIndex,
                                                   unlockedTiers: records.mapValues { $0.unlockedTier })
            .flatMap { $0.exercises }
        let results = ExerciseUnlockService.results(from: session.sets.map { (name: $0.exercise.name, reps: $0.reps) })
        var seen = Set<String>()
        for exercise in planned {
            // Equipment alternatives aren't ladder tiers, so they don't build streaks.
            guard let tier = exercise.tier,
                  seen.insert(exercise.ladderID).inserted,
                  let result = results[exercise.exerciseName],
                  let ladder = ExerciseCatalog.ladder(exercise.ladderID) else { continue }
            let record: ExerciseProgress
            if let existing = records[exercise.ladderID] {
                record = existing
            } else {
                record = ExerciseProgress(ladderID: exercise.ladderID)
                context.insert(record)
                records[exercise.ladderID] = record
            }
            let hit = ExerciseUnlockService.hitTarget(result, setCount: exercise.setCount,
                                                      targetReps: exercise.targetReps)
            let next = ExerciseCatalog.nextTier(ladder, equipment: input.availableEquipment, after: tier)
            let updated = ExerciseUnlockService.apply(hit: hit, to: record.state, nextTier: next)
            record.streak = updated.streak
            record.unlockedTier = updated.unlockedTier
        }
    }

    static func templateName(_ workout: PathWorkout) -> String { "Training Path · \(workout.title)" }

    static func signature(_ workouts: [PathWorkout]) -> String {
        workouts.map { workout in
            workout.title + ":" + workout.exercises
                .map { "\($0.exerciseName)×\($0.setCount)×\($0.targetReps)" }
                .joined(separator: ",")
        }.joined(separator: "|")
    }

    /// Creates or rewrites this feature's workout templates when the current phase's plan changes.
    /// Templates the user deleted come back only when the plan next changes.
    private func refreshTemplates(input: ProfileInput, progress: TrainingProgress,
                                  unlockedTiers: [String: Int]) throws {
        let workouts = TrainingPathService.workouts(for: input, levelIndex: progress.levelIndex,
                                                    unlockedTiers: unlockedTiers)
        let signature = Self.signature(workouts)
        guard signature != progress.templateSignature else { return }
        let library = try context.fetch(FetchDescriptor<Exercise>())
        let templates = try context.fetch(FetchDescriptor<WorkoutTemplate>())
        let previousIDs = progress.ownedTemplateIDs
        var owned: [UUID] = []
        for (index, workout) in workouts.enumerated() {
            let existing: WorkoutTemplate?
            if index < previousIDs.count {
                existing = templates.first(where: { $0.id == previousIDs[index] })
            } else {
                existing = nil
            }
            let template = existing ?? WorkoutTemplate(name: Self.templateName(workout))
            if existing == nil { context.insert(template) }
            template.name = Self.templateName(workout)
            let oldEntries = template.exercises
            template.exercises = workout.exercises.enumerated().compactMap { order, planned in
                guard let exercise = library.first(where: { $0.name == planned.exerciseName }) else { return nil }
                return WorkoutTemplateExercise(exercise: exercise, setCount: planned.setCount,
                                               targetReps: planned.targetReps, orderIndex: order)
            }
            for entry in oldEntries { context.delete(entry) }
            owned.append(template.id)
        }
        for id in previousIDs.dropFirst(workouts.count) {
            if let surplus = templates.first(where: { $0.id == id }) { context.delete(surplus) }
        }
        progress.ownedTemplateIDs = owned
        progress.templateSignature = signature
    }
}
