import Foundation
import Observation
import SwiftData

struct TierStatus: Identifiable, Equatable {
    let name: String
    let isUnlocked: Bool
    let isActive: Bool
    let isAvailable: Bool
    var id: String { name }
}

struct LadderStatus: Identifiable, Equatable {
    let id: String
    let title: String
    let streak: Int
    let streakGoal: Int
    let hasNextTier: Bool
    let tiers: [TierStatus]

    var streakText: String {
        hasNextTier ? "\(streak) of \(streakGoal) sessions on target to unlock the next variation"
                    : "Hardest variation available with your equipment"
    }
}

/// Where the user is on the path, as plain values.
struct PathPosition: Equatable {
    var level: Int
    var phase: Int
    var attempt: Int
    var phaseStart: Date
    var isComplete: Bool
    var lastRate: Double?
    var lastDecision: PhaseDecision?
}

/// Everything the Training Path screen displays.
struct TrainingDashboard: Equatable {
    let levelNumber: Int
    let levelCount: Int
    let levelName: String
    let phaseNumber: Int
    let phaseCount: Int
    let attempt: Int
    let stageText: String
    let phaseRate: Double
    let milestoneProgress: Double
    let milestoneText: String
    let requirementText: String
    let lastResultText: String?
    let isComplete: Bool
    let workouts: [PathWorkout]
    let ladders: [LadderStatus]
}

@Observable final class TrainingPathViewModel {
    var goal: FitnessGoal = .general
    var experience: TrainingExperience = .beginner
    var daysPerWeek = 3
    var equipment: Set<TrainingEquipment> = [.dumbbells, .barbell, .machines]
    var focus: TrainingFocus = .balanced
    var isEditingProfile = false
    var errorMessage: String?
    private(set) var hasProfile = false
    private(set) var dashboard: TrainingDashboard?

    var showsSetup: Bool { !hasProfile || isEditingProfile }
    var canCreate: Bool { TrainingPathConfig.daysPerWeek.contains(daysPerWeek) }
    var input: ProfileInput {
        ProfileInput(goal: goal, experience: experience, daysPerWeek: daysPerWeek, equipment: equipment, focus: focus)
    }

    func isSelected(_ item: TrainingEquipment) -> Bool {
        item == .bodyweight || equipment.contains(item)
    }

    func setEquipment(_ item: TrainingEquipment, selected: Bool) {
        guard item != .bodyweight else { return }
        if selected { equipment.insert(item) } else { equipment.remove(item) }
    }

    func beginChangePlan() { isEditingProfile = true }
    func cancelChangePlan() { isEditingProfile = false }

    /// Applies saved workouts to progress and rebuilds the dashboard. Safe to call often.
    func load(context: ModelContext, sessions: [WorkoutSession], now: Date = .now) {
        let repository = TrainingProgressRepository(context: context)
        do {
            try repository.sync(sessions: sessions, now: now)
            guard let profile = try repository.profile(), let progress = try repository.progress() else {
                hasProfile = false
                dashboard = nil
                return
            }
            hasProfile = true
            if !isEditingProfile { fill(from: profile.input) }
            let start = profile.createdAt
            let dates = sessions.filter { $0.date >= start && !$0.sets.isEmpty }.map { $0.date }
            let position = PathPosition(level: progress.levelIndex, phase: progress.phaseIndex,
                                        attempt: progress.attempt, phaseStart: progress.phaseStart,
                                        isComplete: progress.isComplete, lastRate: progress.lastRate,
                                        lastDecision: progress.lastDecision)
            let streaks = try repository.exerciseProgress().mapValues { $0.state }
            dashboard = Self.dashboard(input: profile.input, position: position, sessionDates: dates,
                                       streaks: streaks, now: now)
        } catch {
            errorMessage = "Could not update your training path: \(error.localizedDescription)"
        }
    }

    func createPath(context: ModelContext, sessions: [WorkoutSession], now: Date = .now) {
        guard canCreate else {
            errorMessage = "Choose between \(TrainingPathConfig.daysPerWeek.lowerBound) and \(TrainingPathConfig.daysPerWeek.upperBound) training days per week."
            return
        }
        do {
            try TrainingProgressRepository(context: context).createPath(input, now: now)
            isEditingProfile = false
            load(context: context, sessions: sessions, now: now)
        } catch {
            context.rollback()
            errorMessage = "Could not create your training path: \(error.localizedDescription)"
        }
    }

    private func fill(from input: ProfileInput) {
        goal = input.goal
        experience = input.experience
        daysPerWeek = input.daysPerWeek
        equipment = input.equipment
        focus = input.focus
    }

    static func percent(_ rate: Double) -> String { "\(Int((rate * 100).rounded()))%" }

    static func dashboard(input: ProfileInput, position: PathPosition, sessionDates: [Date],
                          streaks: [String: StreakState], now: Date) -> TrainingDashboard {
        let path = TrainingPathService.generate(profile: input, unlockedTiers: streaks.mapValues { $0.unlockedTier })
        let levelIndex = min(max(0, position.level), path.levels.count - 1)
        let level = path.levels[levelIndex]
        let phaseIndex = min(max(0, position.phase), level.phases.count - 1)
        let phase = level.phases[phaseIndex]
        let stage = ProgressionService.stage(phaseStart: position.phaseStart, now: now)
        let rate = ProgressionService.currentRate(sessionDates: sessionDates, phaseStart: position.phaseStart,
                                                  daysPerWeek: input.daysPerWeek, now: now)
        let threshold = percent(TrainingPathConfig.advanceThreshold)

        let stageText: String
        let requirementText: String
        if position.isComplete {
            stageText = "Path complete"
            requirementText = "You finished every phase. Keep training, or change your plan to start a new path."
        } else {
            switch stage {
            case .training(let week):
                stageText = "Week \(week) of \(TrainingPathConfig.phaseWeeks)"
                requirementText = "Complete an average of at least \(threshold) of your \(input.daysPerWeek) planned workouts per week across all \(TrainingPathConfig.phaseWeeks) weeks. A recovery week follows; its workouts don't count."
            case .recovery:
                stageText = "Recovery week"
                requirementText = ProgressionService.meetsThreshold(rate)
                    ? "Phase finished at \(percent(rate)). You advance when this recovery week ends."
                    : "Phase finished at \(percent(rate)), below \(threshold). This phase repeats after the recovery week."
            }
        }

        let completedPhases = path.phasesBefore(level: levelIndex, phase: phaseIndex) + (position.isComplete ? 1 : 0)
        let milestoneText: String
        if position.isComplete {
            milestoneText = "All \(path.totalPhases) phases complete"
        } else if phaseIndex + 1 < level.phases.count {
            milestoneText = "Next: phase \(phaseIndex + 2) of \(level.name)"
        } else if levelIndex + 1 < path.levels.count {
            milestoneText = "Next: Level \(levelIndex + 2), \(path.levels[levelIndex + 1].name)"
        } else {
            milestoneText = "Next: finish the path"
        }

        var lastResultText: String?
        if let lastRate = position.lastRate, let decision = position.lastDecision {
            switch decision {
            case .advance: lastResultText = "Last phase finished at \(percent(lastRate)): advanced."
            case .repeatPhase: lastResultText = "Last phase finished at \(percent(lastRate)): repeating it."
            case .pathComplete: lastResultText = "Final phase finished at \(percent(lastRate))."
            }
        }

        var seen = Set<String>()
        let ladders = phase.workouts.flatMap { $0.exercises }.compactMap { exercise -> LadderStatus? in
            guard seen.insert(exercise.ladderID).inserted,
                  let ladder = ExerciseCatalog.ladder(exercise.ladderID) else { return nil }
            let state = streaks[ladder.id] ?? StreakState()
            let available = Set(ExerciseCatalog.availableTiers(ladder, equipment: input.availableEquipment))
            let highest = max(state.unlockedTier, exercise.tier)
            let tiers = ladder.tiers.enumerated().map { index, name in
                TierStatus(name: name, isUnlocked: index <= highest, isActive: index == exercise.tier,
                           isAvailable: available.contains(index))
            }
            let next = ExerciseCatalog.nextTier(ladder, equipment: input.availableEquipment, after: exercise.tier)
            return LadderStatus(id: ladder.id, title: ladder.title, streak: state.streak,
                                streakGoal: TrainingPathConfig.unlockStreak, hasNextTier: next != nil, tiers: tiers)
        }

        return TrainingDashboard(
            levelNumber: level.number, levelCount: path.levels.count, levelName: level.name,
            phaseNumber: phase.number, phaseCount: level.phases.count, attempt: position.attempt,
            stageText: stageText, phaseRate: rate,
            milestoneProgress: path.totalPhases > 0 ? Double(completedPhases) / Double(path.totalPhases) : 0,
            milestoneText: milestoneText, requirementText: requirementText, lastResultText: lastResultText,
            isComplete: position.isComplete, workouts: phase.workouts, ladders: ladders)
    }
}
