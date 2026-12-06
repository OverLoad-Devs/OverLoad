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
    /// The equipment alternative trained instead, when no tier fits the user's equipment.
    var alternativeName: String? = nil

    var streakText: String {
        if let alternativeName {
            return "Using \(alternativeName) with your equipment. Add equipment to unlock this ladder."
        }
        return hasNextTier ? "\(streak) of \(streakGoal) sessions on target to unlock the next variation"
                           : "Hardest variation available with your equipment"
    }
}

/// One column of the setup calendar.
struct WeekdayOption: Identifiable, Equatable {
    /// Calendar numbering, 1 = Sunday.
    let weekday: Int
    let shortName: String
    let fullName: String
    var id: Int { weekday }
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
    // MARK: Setup draft

    var step: TrainingSetupStep = .goal
    /// Nil until a new user picks one, so the first step asks for a deliberate choice.
    var selectedGoal: FitnessGoal?
    var experience: TrainingExperience = .beginner
    var focus: TrainingFocus = .balanced
    private(set) var trainingDays: Set<Int> = []
    private(set) var equipment: Set<TrainingEquipment> = []
    /// Chosen explicitly, so an untouched gym isn't mistaken for "no equipment".
    private(set) var isBodyweightOnly = false
    /// Short confirmation of the last equipment change, such as "Squat rack added".
    private(set) var equipmentFeedback: String?
    var isEditingProfile = false
    var errorMessage: String?
    /// Week order and day names; tests pin it so they don't depend on the device locale.
    var calendar: Calendar = .current

    private(set) var hasProfile = false
    private(set) var dashboard: TrainingDashboard?
    /// The saved profile, used to pre-fill setup and to discard cancelled edits.
    private var savedInput: ProfileInput?
    private var unlockedTiers: [String: Int] = [:]

    var showsSetup: Bool { !hasProfile || isEditingProfile }

    /// Workouts planned per week: every selected day, up to the configured maximum.
    var daysPerWeek: Int { min(trainingDays.count, TrainingPathConfig.daysPerWeek.upperBound) }

    var input: ProfileInput {
        ProfileInput(goal: selectedGoal ?? .general, experience: experience, daysPerWeek: daysPerWeek,
                     equipment: equipment, focus: focus,
                     trainingDays: weekdays.map(\.weekday).filter { trainingDays.contains($0) })
    }

    func isComplete(_ step: TrainingSetupStep) -> Bool {
        switch step {
        case .goal: return selectedGoal != nil
        case .availability: return trainingDays.count >= TrainingPathConfig.daysPerWeek.lowerBound
        case .equipment: return isBodyweightOnly || !equipment.isEmpty
        }
    }

    var canContinue: Bool { isComplete(step) }
    var canCreate: Bool { TrainingSetupStep.allCases.allSatisfy(isComplete) }
    var isLastStep: Bool { step == TrainingSetupStep.allCases.last }

    /// Earlier steps are always reachable; later ones once every step before them is done.
    func canGo(to target: TrainingSetupStep) -> Bool {
        target.rawValue <= step.rawValue
            || TrainingSetupStep.allCases.filter { $0.rawValue < target.rawValue }.allSatisfy(isComplete)
    }

    func next() {
        guard canContinue, let following = TrainingSetupStep(rawValue: step.rawValue + 1) else { return }
        step = following
    }

    func back() {
        guard let previous = TrainingSetupStep(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    func go(to target: TrainingSetupStep) {
        guard canGo(to: target) else { return }
        step = target
    }

    // MARK: Goal

    func selectGoal(_ goal: FitnessGoal) { selectedGoal = goal }

    // MARK: Weekly availability

    /// The seven days in the user's locale order (Sunday or Monday first).
    var weekdays: [WeekdayOption] {
        let short = calendar.shortWeekdaySymbols
        let full = calendar.weekdaySymbols
        return (0..<7).map { offset in
            let weekday = (calendar.firstWeekday - 1 + offset) % 7 + 1
            return WeekdayOption(weekday: weekday, shortName: short[weekday - 1], fullName: full[weekday - 1])
        }
    }

    func isTrainingDay(_ weekday: Int) -> Bool { trainingDays.contains(weekday) }

    func toggleDay(_ weekday: Int) {
        guard (1...7).contains(weekday) else { return }
        if trainingDays.remove(weekday) == nil { trainingDays.insert(weekday) }
    }

    /// Suggested workout for each selected day, in week order: the plan's workouts rotate over the
    /// first `daysPerWeek` days, and any extra available days are flexible.
    var rotation: [Int: String] {
        let titles = TrainingPathService.workouts(for: input, levelIndex: 0, unlockedTiers: unlockedTiers).map(\.title)
        var result: [Int: String] = [:]
        for (index, weekday) in input.trainingDays.enumerated() {
            result[weekday] = index < daysPerWeek && !titles.isEmpty ? titles[index % titles.count] : Self.flexLabel
        }
        return result
    }

    static let flexLabel = "Flex"

    /// Fits a rotation title under a narrow day tile: "Day A" → "A".
    static func shortRotationLabel(_ title: String) -> String {
        title.hasPrefix("Day ") ? String(title.dropFirst(4)) : title
    }

    var availabilitySummary: String {
        let minimum = TrainingPathConfig.daysPerWeek.lowerBound
        let maximum = TrainingPathConfig.daysPerWeek.upperBound
        let count = trainingDays.count
        switch count {
        case 0:
            return "Tap the days you can train. Pick at least \(minimum)."
        case ..<minimum:
            return "Pick at least \(minimum - count) more day\(minimum - count == 1 ? "" : "s") to continue."
        case ...maximum:
            let split = count >= TrainingPathConfig.splitThreshold ? "an upper/lower split" : "full-body A/B workouts"
            return "\(count) workouts a week with \(split)."
        default:
            return "\(count) days available. Your plan schedules \(maximum) workouts a week; the other days are flexible for rest or a missed session."
        }
    }

    // MARK: Equipment

    func isSelected(_ item: TrainingEquipment) -> Bool { equipment.contains(item) }

    func toggleEquipment(_ item: TrainingEquipment) {
        guard TrainingEquipment.gymItems.contains(item) else { return }
        if equipment.remove(item) == nil {
            equipment.insert(item)
            isBodyweightOnly = false
            equipmentFeedback = "\(item.title) added"
        } else {
            equipmentFeedback = "\(item.title) removed"
        }
    }

    /// Selecting "no equipment" clears the gym; tapping it again undoes the choice.
    func toggleBodyweightOnly() {
        if isBodyweightOnly {
            isBodyweightOnly = false
            equipmentFeedback = nil
        } else {
            equipment.removeAll()
            isBodyweightOnly = true
            equipmentFeedback = "Bodyweight only"
        }
    }

    var selectedCardio: [TrainingEquipment] { TrainingEquipment.gymItems.filter { $0.isCardio && equipment.contains($0) } }

    var equipmentSummary: String {
        if isBodyweightOnly { return "Bodyweight only" }
        let count = equipment.count
        return count == 0 ? "Nothing selected yet" : "\(count) item\(count == 1 ? "" : "s") selected"
    }

    /// Distinct exercises the first level would use with the current choices.
    var planPreview: [String] {
        var seen = Set<String>()
        return TrainingPathService.workouts(for: input, levelIndex: 0, unlockedTiers: unlockedTiers)
            .flatMap(\.exercises).map(\.exerciseName)
            .filter { seen.insert($0).inserted }
    }

    // MARK: Lifecycle

    func beginChangePlan() {
        if let savedInput { fill(from: savedInput) }
        step = .goal
        isEditingProfile = true
    }

    /// Leaves setup and discards unsaved choices, so reopening shows the saved plan.
    func cancelChangePlan() {
        isEditingProfile = false
        if let savedInput { fill(from: savedInput) }
        step = .goal
    }

    /// Applies saved workouts to progress and rebuilds the dashboard. Safe to call often.
    func load(context: ModelContext, sessions: [WorkoutSession], now: Date = .now) {
        let repository = TrainingProgressRepository(context: context)
        do {
            try repository.sync(sessions: sessions, now: now)
            guard let profile = try repository.profile(), let progress = try repository.progress() else {
                hasProfile = false
                savedInput = nil
                dashboard = nil
                return
            }
            hasProfile = true
            let saved = profile.input
            savedInput = saved
            let start = profile.createdAt
            let dates = sessions.filter { $0.date >= start && !$0.sets.isEmpty }.map { $0.date }
            let position = PathPosition(level: progress.levelIndex, phase: progress.phaseIndex,
                                        attempt: progress.attempt, phaseStart: progress.phaseStart,
                                        isComplete: progress.isComplete, lastRate: progress.lastRate,
                                        lastDecision: progress.lastDecision)
            let streaks = try repository.exerciseProgress().mapValues { $0.state }
            unlockedTiers = streaks.mapValues { $0.unlockedTier }
            if !isEditingProfile { fill(from: saved) }
            dashboard = Self.dashboard(input: saved, position: position, sessionDates: dates,
                                       streaks: streaks, now: now)
        } catch {
            errorMessage = "Could not update your training path: \(error.localizedDescription)"
        }
    }

    func createPath(context: ModelContext, sessions: [WorkoutSession], now: Date = .now) {
        guard canCreate else {
            errorMessage = "Choose a goal, at least \(TrainingPathConfig.daysPerWeek.lowerBound) training days and your equipment before finishing setup."
            return
        }
        do {
            try TrainingProgressRepository(context: context).createPath(input, now: now)
            isEditingProfile = false
            step = .goal
            equipmentFeedback = nil
            load(context: context, sessions: sessions, now: now)
        } catch {
            context.rollback()
            errorMessage = "Could not create your training path: \(error.localizedDescription)"
        }
    }

    private func fill(from input: ProfileInput) {
        selectedGoal = input.goal
        experience = input.experience
        focus = input.focus
        let days = input.trainingDays.isEmpty
            ? TrainingPathConfig.defaultTrainingDays(count: input.daysPerWeek) : input.trainingDays
        trainingDays = Set(days.filter { (1...7).contains($0) })
        equipment = input.equipment.filter { !$0.isLegacy }
        isBodyweightOnly = equipment.isEmpty
        equipmentFeedback = nil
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
            guard let activeTier = exercise.tier else {
                // An equipment alternative stands in; none of the ladder's tiers fit the equipment.
                let tiers = ladder.tiers.enumerated().map { index, name in
                    TierStatus(name: name, isUnlocked: index <= state.unlockedTier, isActive: false, isAvailable: false)
                }
                return LadderStatus(id: ladder.id, title: ladder.title, streak: 0,
                                    streakGoal: TrainingPathConfig.unlockStreak, hasNextTier: false, tiers: tiers,
                                    alternativeName: exercise.exerciseName)
            }
            let available = Set(ExerciseCatalog.availableTiers(ladder, equipment: input.availableEquipment))
            let highest = max(state.unlockedTier, activeTier)
            let tiers = ladder.tiers.enumerated().map { index, name in
                TierStatus(name: name, isUnlocked: index <= highest, isActive: index == activeTier,
                           isAvailable: available.contains(index))
            }
            let next = ExerciseCatalog.nextTier(ladder, equipment: input.availableEquipment, after: activeTier)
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
