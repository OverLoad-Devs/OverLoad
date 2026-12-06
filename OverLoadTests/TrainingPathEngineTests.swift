import Foundation
import Testing
@testable import OverLoad

struct TrainingPathEngineTests {
    private let start = Date(timeIntervalSince1970: 1_700_000_000)
    private let day: TimeInterval = 86_400
    /// Every strength item; what pre-gym-step profiles with dumbbells, barbell and machines expand to.
    static let fullGym: Set<TrainingEquipment> = [.dumbbells, .barbell, .bench, .squatRack, .pullUpBar,
                                                   .cableMachine, .legPress]
    private let profile = ProfileInput(goal: .muscle, experience: .beginner, daysPerWeek: 3,
                                       equipment: TrainingPathEngineTests.fullGym, focus: .balanced)

    private func exercises(_ equipment: Set<TrainingEquipment>, unlocked: [String: Int] = [:]) -> [PathExercise] {
        let input = ProfileInput(goal: .general, experience: .beginner, daysPerWeek: 3, equipment: equipment, focus: .balanced)
        return TrainingPathService.workouts(for: input, levelIndex: 0, unlockedTiers: unlocked).flatMap(\.exercises)
    }

    private func exercise(_ ladderID: String, _ equipment: Set<TrainingEquipment>,
                          unlocked: [String: Int] = [:]) -> PathExercise? {
        exercises(equipment, unlocked: unlocked).first { $0.ladderID == ladderID }
    }

    private func dates(_ days: [Int]) -> [Date] { days.map { start.addingTimeInterval(Double($0) * day) } }

    // MARK: Exercise unlocks

    @Test func briefStreakTableUnlocksOnSixthConsecutiveHit() {
        var state = StreakState()
        var streaks: [Int] = []
        for hit in [true, true, false, true, true] {
            state = ExerciseUnlockService.apply(hit: hit, to: state, nextTier: 1)
            streaks.append(state.streak)
        }
        #expect(streaks == [1, 2, 0, 1, 2])
        #expect(state.unlockedTier == 0)
        state = ExerciseUnlockService.apply(hit: true, to: state, nextTier: 1)
        #expect(state.unlockedTier == 1)
        #expect(state.streak == 0)
    }

    @Test func unlockedVariationsSurviveAMiss() {
        let state = ExerciseUnlockService.apply(hit: false, to: StreakState(streak: 2, unlockedTier: 2), nextTier: nil)
        #expect(state.streak == 0)
        #expect(state.unlockedTier == 2)
    }

    @Test func hardestTierCapsStreakWithoutUnlocking() {
        var state = StreakState(streak: 0, unlockedTier: 1)
        for _ in 0..<5 { state = ExerciseUnlockService.apply(hit: true, to: state, nextTier: nil) }
        #expect(state.streak == TrainingPathConfig.unlockStreak)
        #expect(state.unlockedTier == 1)
    }

    @Test func targetNeedsPlannedSetsAtTargetReps() {
        #expect(!ExerciseUnlockService.hitTarget(ExerciseResult(exerciseName: "Squat", reps: [10, 10, 9]),
                                                 setCount: 3, targetReps: 10))
        #expect(ExerciseUnlockService.hitTarget(ExerciseResult(exerciseName: "Squat", reps: [10, 11, 10, 8]),
                                                setCount: 3, targetReps: 10))
    }

    @Test func resultsIgnoreInvalidSetsAndGroupByExercise() {
        let results = ExerciseUnlockService.results(from: [(name: "Squat", reps: 10), (name: "Squat", reps: 0),
                                                           (name: "Bench Press", reps: 8)])
        #expect(results["Squat"]?.reps == [10])
        #expect(results["Bench Press"]?.reps == [8])
    }

    // MARK: Phase progression

    @Test func eightyPercentAdvancesAndBelowRepeats() {
        let path = TrainingPathService.generate(profile: profile)
        #expect(ProgressionService.decide(rate: 0.8, level: 0, phase: 0, path: path) == .advance)
        #expect(ProgressionService.decide(rate: 0.79, level: 0, phase: 0, path: path) == .repeatPhase)
        // 4 of 5 planned workouts each week is exactly 80%.
        let rate = ProgressionService.phaseRate(sessionDates: dates([0, 1, 2, 3, 7, 8, 9, 10, 14, 15, 16, 17, 21, 22, 23, 24]),
                                                phaseStart: start, daysPerWeek: 5)
        #expect(ProgressionService.meetsThreshold(rate))
    }

    @Test func weeklyRateIsCappedAndAveraged() {
        // Week 1: 4 of 3 (capped to 100%), week 2: 1 of 3, weeks 3–4: none.
        let rates = ProgressionService.weekRates(sessionDates: dates([0, 1, 2, 3, 8]), phaseStart: start, daysPerWeek: 3)
        #expect(rates[0] == 1)
        #expect(abs(rates[1] - 1.0 / 3.0) < 1e-9)
        #expect(rates[2] == 0 && rates[3] == 0)
    }

    @Test func recoveryWeekFollowsFourTrainingWeeksAndDoesNotCount() {
        #expect(ProgressionService.stage(phaseStart: start, now: start) == .training(week: 1))
        #expect(ProgressionService.stage(phaseStart: start, now: start.addingTimeInterval(27 * day)) == .training(week: 4))
        #expect(ProgressionService.stage(phaseStart: start, now: start.addingTimeInterval(29 * day)) == .recovery)
        #expect(ProgressionService.phaseRate(sessionDates: dates([28, 30, 32]), phaseStart: start, daysPerWeek: 3) == 0)
    }

    @Test func finalPhaseCompletesPath() {
        let path = TrainingPathService.generate(profile: profile)
        #expect(path.levels.count == 3)
        #expect(path.totalPhases == 6)
        let afterFoundation = ProgressionService.next(level: 0, phase: 1, path: path)
        #expect(afterFoundation?.level == 1)
        #expect(afterFoundation?.phase == 0)
        #expect(ProgressionService.next(level: 2, phase: 1, path: path)?.level == nil)
        #expect(ProgressionService.decide(rate: 1, level: 2, phase: 1, path: path) == .pathComplete)
    }

    // MARK: Path generation

    @Test func generationIsDeterministicAndPersonalized() {
        #expect(TrainingPathService.generate(profile: profile) == TrainingPathService.generate(profile: profile))
        var intermediate = profile
        intermediate.experience = .intermediate
        #expect(TrainingPathService.generate(profile: intermediate).totalPhases == 3)
        var fourDays = profile
        fourDays.daysPerWeek = 4
        #expect(TrainingPathService.workouts(for: fourDays, levelIndex: 0, unlockedTiers: [:]).map(\.title) == ["Upper", "Lower"])
        let strength = TrainingPathService.workouts(for: ProfileInput(goal: .strength, experience: .beginner, daysPerWeek: 3,
                                                                      equipment: profile.equipment, focus: .balanced),
                                                    levelIndex: 2, unlockedTiers: [:])
        #expect(strength[0].exercises.allSatisfy { $0.setCount == 5 && $0.targetReps == 6 })
    }

    @Test func enduranceUsesHigherRepsWithTheUsualSetProgression() {
        let first = TrainingPathConfig.prescription(goal: .endurance, levelIndex: 0)
        let third = TrainingPathConfig.prescription(goal: .endurance, levelIndex: 2)
        #expect(first.sets == 2 && first.reps == 15)
        #expect(third.sets == 4 && third.reps == 15)
        var endurance = profile
        endurance.goal = .endurance
        let planned = TrainingPathService.workouts(for: endurance, levelIndex: 0, unlockedTiers: [:]).flatMap(\.exercises)
        #expect(planned.allSatisfy { $0.setCount == 2 && $0.targetReps == 15 })
    }

    @Test func bodyweightOnlyGetsAFullPlanOfAlternatives() {
        let planned = exercises([])
        #expect(planned.map(\.exerciseName) == ["Bodyweight Squat", "Push-up", "Inverted Row", "Crunch",
                                                "Glute Bridge", "Calf Raise"])
        #expect(planned.filter(\.isAlternative).count == 5)
        #expect(planned.first { $0.exerciseName == "Calf Raise" }?.tier == 0)
        #expect(!planned.map(\.exerciseName).contains("Pull-up"))
        // Cardio machines don't change a strength plan.
        #expect(exercises([.treadmill, .bike]) == planned)
    }

    @Test func eachGymItemGatesTheExercisesThatNeedIt() {
        #expect(exercise("squat", [.barbell])?.exerciseName == "Bodyweight Squat")
        #expect(exercise("squat", [.barbell, .dumbbells])?.exerciseName == "Goblet Squat")
        #expect(exercise("squat", [.barbell, .squatRack])?.exerciseName == "Squat")
        #expect(exercise("horizontalPush", [.barbell])?.exerciseName == "Push-up")
        #expect(exercise("horizontalPush", [.dumbbells, .bench])?.exerciseName == "Dumbbell Bench Press")
        #expect(exercise("horizontalPush", [.barbell, .bench])?.exerciseName == "Bench Press")
        #expect(exercise("verticalPull", [.pullUpBar])?.exerciseName == "Pull-up")
        #expect(exercise("verticalPull", [.cableMachine])?.exerciseName == "Lat Pulldown")
        #expect(exercise("verticalPull", [.dumbbells]) == nil)
        #expect(exercise("hinge", [.dumbbells])?.exerciseName == "Dumbbell Romanian Deadlift")
        #expect(exercise("hinge", [.barbell])?.exerciseName == "Romanian Deadlift")
    }

    @Test func legacyEquipmentExpandsToTheSamePlan() {
        let expanded = TrainingEquipment.expandingLegacy([.dumbbells, .barbell, .machines])
        #expect(expanded == Self.fullGym)
        #expect(TrainingEquipment.expandingLegacy([.bodyweight]) == [.pullUpBar])
        let legacy = ProfileInput(goal: .muscle, experience: .beginner, daysPerWeek: 3, equipment: expanded, focus: .balanced)
        let planned = TrainingPathService.workouts(for: legacy, levelIndex: 0, unlockedTiers: [:])
        #expect(planned.map { $0.exercises.map(\.exerciseName) } == [
            ["Leg Press", "Bench Press", "Barbell Row", "Cable Crunch"],
            ["Hip Thrust", "Overhead Press", "Lat Pulldown", "Calf Raise"]
        ])
        #expect(planned.flatMap(\.exercises).allSatisfy { !$0.isAlternative })
    }

    @Test func equipmentFiltersExercisesAndUnlocksChooseVariations() {
        let base = TrainingPathService.workouts(for: profile, levelIndex: 0, unlockedTiers: [:]).flatMap(\.exercises)
        #expect(base.first { $0.ladderID == "squat" }?.exerciseName == "Leg Press")
        let unlocked = TrainingPathService.workouts(for: profile, levelIndex: 0, unlockedTiers: ["squat": 1]).flatMap(\.exercises)
        #expect(unlocked.first { $0.ladderID == "squat" }?.exerciseName == "Squat")
    }

    // MARK: Dashboard

    @Test func dashboardExplainsRecoveryWeekDecision() {
        let position = PathPosition(level: 0, phase: 0, attempt: 1, phaseStart: start, isComplete: false,
                                    lastRate: nil, lastDecision: nil)
        let full = TrainingPathViewModel.dashboard(input: profile, position: position,
                                                   sessionDates: dates([0, 2, 4, 7, 9, 11, 14, 16, 18, 21, 23, 25]),
                                                   streaks: ["squat": StreakState(streak: 2, unlockedTier: 0)],
                                                   now: start.addingTimeInterval(30 * day))
        #expect(full.stageText == "Recovery week")
        #expect(full.phaseRate == 1)
        #expect(full.requirementText.contains("You advance"))
        #expect(full.milestoneText == "Next: phase 2 of Foundation")
        let squat = full.ladders.first { $0.id == "squat" }
        #expect(squat?.streak == 2)
        #expect(squat?.tiers.map(\.isUnlocked) == [true, false])

        let sparse = TrainingPathViewModel.dashboard(input: profile, position: position, sessionDates: dates([0]),
                                                     streaks: [:], now: start.addingTimeInterval(30 * day))
        #expect(sparse.requirementText.contains("repeats"))
    }

    @Test func dashboardNamesTheAlternativeInUse() {
        let position = PathPosition(level: 0, phase: 0, attempt: 1, phaseStart: start, isComplete: false,
                                    lastRate: nil, lastDecision: nil)
        let bodyweight = ProfileInput(goal: .general, experience: .beginner, daysPerWeek: 3, equipment: [], focus: .balanced)
        let dashboard = TrainingPathViewModel.dashboard(input: bodyweight, position: position, sessionDates: [],
                                                        streaks: ["squat": StreakState(streak: 0, unlockedTier: 1)],
                                                        now: start.addingTimeInterval(day))
        let squat = dashboard.ladders.first { $0.id == "squat" }
        #expect(squat?.alternativeName == "Bodyweight Squat")
        #expect(squat?.hasNextTier == false)
        #expect(squat?.tiers.allSatisfy { !$0.isAvailable && !$0.isActive } == true)
        #expect(squat?.streakText.contains("Bodyweight Squat") == true)
        let calves = dashboard.ladders.first { $0.id == "calves" }
        #expect(calves?.alternativeName == nil)
    }
}
