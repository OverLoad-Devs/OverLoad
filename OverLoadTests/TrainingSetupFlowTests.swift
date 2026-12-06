import Foundation
import SwiftData
import Testing
@testable import OverLoad

@MainActor struct TrainingSetupFlowTests {
    private let start = Date(timeIntervalSince1970: 1_700_000_000)

    /// Monday-first English calendar, so results don't depend on the device locale.
    private func makeModel() -> TrainingPathViewModel {
        let model = TrainingPathViewModel()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        calendar.firstWeekday = 2
        model.calendar = calendar
        return model
    }

    @Test func eachStepNeedsItsChoiceBeforeContinuing() {
        let model = makeModel()
        #expect(model.step == .goal)
        #expect(!model.canContinue)
        model.next()
        #expect(model.step == .goal)
        #expect(!model.canGo(to: .availability))

        model.selectGoal(.endurance)
        model.next()
        #expect(model.step == .availability)
        model.toggleDay(2)
        #expect(!model.canContinue)
        model.toggleDay(4)
        #expect(model.canContinue)
        model.next()
        #expect(model.step == .equipment)
        #expect(model.isLastStep)
        #expect(!model.canContinue)
        #expect(!model.canCreate)

        model.toggleEquipment(.dumbbells)
        #expect(model.canContinue && model.canCreate)
        model.back()
        #expect(model.step == .availability)
        model.go(to: .goal)
        #expect(model.step == .goal)
        #expect(model.canGo(to: .equipment))
        model.back()
        #expect(model.step == .goal)
    }

    @Test func weekFollowsTheCalendarAndCapsPlannedWorkouts() {
        let model = makeModel()
        #expect(model.weekdays.map(\.shortName) == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
        #expect(model.weekdays.map(\.weekday) == [2, 3, 4, 5, 6, 7, 1])
        #expect(model.availabilitySummary.contains("at least 2"))
        model.toggleDay(2)
        #expect(model.availabilitySummary.contains("1 more day"))
        for weekday in 3...7 { model.toggleDay(weekday) }
        model.toggleDay(1)
        #expect(model.trainingDays.count == 7)
        #expect(model.daysPerWeek == TrainingPathConfig.daysPerWeek.upperBound)
        #expect(model.input.trainingDays == [2, 3, 4, 5, 6, 7, 1])
        #expect(model.availabilitySummary.contains("schedules 5 workouts"))
        model.toggleDay(9)
        #expect(model.trainingDays.count == 7)
        model.toggleDay(1)
        #expect(!model.isTrainingDay(1))
    }

    @Test func rotationAlternatesWorkoutsAndMarksExtraDaysFlexible() {
        let model = makeModel()
        for weekday in [2, 4, 6] { model.toggleDay(weekday) }
        #expect(model.rotation == [2: "Day A", 4: "Day B", 6: "Day A"])
        model.toggleDay(3)
        #expect(model.rotation == [2: "Upper", 3: "Lower", 4: "Upper", 6: "Lower"])
        model.toggleDay(7)
        model.toggleDay(1)
        #expect(model.rotation[7] == "Upper")
        #expect(model.rotation[1] == TrainingPathViewModel.flexLabel)
        #expect(TrainingPathViewModel.shortRotationLabel("Day A") == "A")
        #expect(TrainingPathViewModel.shortRotationLabel("Upper") == "Upper")
    }

    @Test func bodyweightOnlyAndEquipmentAreExclusive() {
        let model = makeModel()
        model.toggleEquipment(.squatRack)
        model.toggleEquipment(.treadmill)
        #expect(model.equipmentFeedback == "Treadmill added")
        #expect(model.selectedCardio == [.treadmill])
        #expect(model.equipmentSummary == "2 items selected")

        model.toggleBodyweightOnly()
        #expect(model.isBodyweightOnly)
        #expect(model.equipment.isEmpty)
        #expect(model.isComplete(.equipment))
        #expect(model.planPreview.contains("Push-up"))

        model.toggleEquipment(.dumbbells)
        #expect(!model.isBodyweightOnly)
        #expect(model.equipment == [.dumbbells])
        #expect(model.planPreview.contains("Goblet Squat"))
        model.toggleEquipment(.dumbbells)
        #expect(model.equipmentFeedback == "Dumbbells removed")
        #expect(!model.isComplete(.equipment))

        model.toggleEquipment(.machines)
        #expect(model.equipment.isEmpty)
        model.toggleBodyweightOnly()
        model.toggleBodyweightOnly()
        #expect(!model.isBodyweightOnly)
    }

    @Test func finishingSavesChoicesAndChangePlanStartsFromThem() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let model = makeModel()
        model.selectGoal(.strength)
        model.focus = .upper
        for weekday in [2, 4, 6, 7] { model.toggleDay(weekday) }
        for item in [TrainingEquipment.barbell, .bench, .squatRack, .treadmill] { model.toggleEquipment(item) }
        model.step = .equipment

        model.createPath(context: context, sessions: [], now: start)
        #expect(model.errorMessage == nil)
        #expect(!model.showsSetup)
        #expect(model.dashboard != nil)
        #expect(model.step == .goal)
        let savedProfile = try TrainingProgressRepository(context: context).profile()
        let saved = try #require(savedProfile)
        #expect(saved.goal == .strength)
        #expect(saved.daysPerWeek == 4)
        #expect(saved.trainingDays == [2, 4, 6, 7])
        #expect(Set(saved.gymEquipment ?? []) == [.barbell, .bench, .squatRack, .treadmill])

        model.beginChangePlan()
        #expect(model.showsSetup)
        #expect(model.step == .goal)
        #expect(model.selectedGoal == .strength)
        #expect(model.focus == .upper)

        // Cancel discards edits, so the next Change Plan shows the saved choices again.
        model.selectGoal(.endurance)
        model.toggleDay(2)
        model.toggleBodyweightOnly()
        model.step = .equipment
        model.cancelChangePlan()
        #expect(!model.showsSetup)
        model.beginChangePlan()
        #expect(model.step == .goal)
        #expect(model.selectedGoal == .strength)
        #expect(model.trainingDays == [2, 4, 6, 7])
        #expect(model.equipment == [.barbell, .bench, .squatRack, .treadmill])
        #expect(!model.isBodyweightOnly)
    }

    @Test func olderProfilesPrefillSpreadOutDaysAndMatchingEquipment() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let repository = TrainingProgressRepository(context: context)
        try repository.createPath(ProfileInput(goal: .muscle, experience: .beginner, daysPerWeek: 3,
                                               equipment: [.barbell, .machines], focus: .balanced), now: start)
        let savedProfile = try repository.profile()
        let legacy = try #require(savedProfile)
        legacy.gymEquipment = nil
        legacy.trainingDays = nil
        try context.save()

        let model = makeModel()
        model.load(context: context, sessions: [], now: start)
        model.beginChangePlan()
        #expect(model.selectedGoal == .muscle)
        #expect(model.trainingDays == [2, 4, 6])
        #expect(model.equipment == [.barbell, .bench, .squatRack, .cableMachine, .legPress, .pullUpBar])
        #expect(!model.isBodyweightOnly)
        #expect(model.canCreate)
    }

    @Test func savedBodyweightOnlyProfileReopensAsBodyweightOnly() throws {
        let container = try AppPersistence.makeContainer(inMemory: true)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let model = makeModel()
        model.selectGoal(.general)
        model.toggleDay(3)
        model.toggleDay(5)
        model.toggleBodyweightOnly()
        model.createPath(context: context, sessions: [], now: start)
        #expect(model.errorMessage == nil)
        model.beginChangePlan()
        #expect(model.isBodyweightOnly)
        #expect(model.equipment.isEmpty)
        #expect(model.isComplete(.equipment))
    }
}
