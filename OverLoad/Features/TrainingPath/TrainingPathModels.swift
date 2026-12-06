import Foundation
import SwiftData

/// The user's personalization inputs. One profile at a time; changing plans replaces it.
@Model final class TrainingProfile {
    @Attribute(.unique) var id: UUID
    var goal: FitnessGoal
    var experience: TrainingExperience
    var daysPerWeek: Int
    /// Coarse categories in profiles saved before the gym step; newer profiles mirror `gymEquipment`.
    var equipment: [TrainingEquipment]
    var focus: TrainingFocus
    /// Path start; sessions saved before this do not count toward progress.
    var createdAt: Date
    /// Weekdays chosen in setup (1 = Sunday). Nil for profiles saved before the calendar step.
    var trainingDays: [Int]?
    /// Individual gym items chosen in setup. Nil for profiles saved before the gym step.
    var gymEquipment: [TrainingEquipment]?

    init(input: ProfileInput, createdAt: Date = .now) {
        id = UUID()
        goal = input.goal
        experience = input.experience
        daysPerWeek = input.daysPerWeek
        let items = TrainingEquipment.allCases.filter { input.equipment.contains($0) }
        equipment = items
        gymEquipment = items
        trainingDays = input.trainingDays
        focus = input.focus
        self.createdAt = createdAt
    }

    /// Older profiles read as individual items and spread-out days, so their plans don't change.
    var input: ProfileInput {
        ProfileInput(goal: goal, experience: experience, daysPerWeek: daysPerWeek,
                     equipment: gymEquipment.map { Set($0) } ?? TrainingEquipment.expandingLegacy(equipment),
                     focus: focus,
                     trainingDays: trainingDays ?? TrainingPathConfig.defaultTrainingDays(count: daysPerWeek))
    }
}

/// Current position on the path plus bookkeeping that keeps sync idempotent.
@Model final class TrainingProgress {
    @Attribute(.unique) var id: UUID
    var levelIndex: Int = 0
    var phaseIndex: Int = 0
    var phaseStart: Date
    var attempt: Int = 1
    var isComplete: Bool = false
    /// Saved sessions already applied to streaks; each session counts once.
    var processedSessionIDs: [UUID] = []
    /// Workout library templates this feature created and keeps up to date.
    var ownedTemplateIDs: [UUID] = []
    var templateSignature: String?
    var lastRate: Double?
    var lastDecision: PhaseDecision?

    init(phaseStart: Date) {
        id = UUID()
        self.phaseStart = phaseStart
    }
}

/// Success streak and highest unlocked variation for one exercise ladder.
@Model final class ExerciseProgress {
    @Attribute(.unique) var ladderID: String
    var streak: Int = 0
    var unlockedTier: Int = 0

    init(ladderID: String) {
        self.ladderID = ladderID
    }

    var state: StreakState { StreakState(streak: streak, unlockedTier: unlockedTier) }
}
