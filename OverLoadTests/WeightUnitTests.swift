import Foundation
import Testing
@testable import OverLoad

struct WeightUnitTests {
    @Test func conversionRoundTripsAndZeroIsBodyweight() {
        let unit = WeightUnit.kilograms
        #expect(abs(unit.pounds(from: unit.displayValue(225)) - 225) < 0.000001)
        #expect(unit.displayValue(0) == 0)
        #expect(abs(unit.pounds(from: 100) - 220.462262185) < 0.000001)
    }

    @Test func switchingUnitsPreservesCompletedDraftAndCanonicalWeight() {
        var set = DraftSet(reps: 10, weight: 135)
        set.toggleCompletion()
        set.changeUnit(to: .kilograms)
        #expect(set.isCompleted)
        #expect(abs(set.weight - 135) < 0.000001)
        set.changeUnit(to: .pounds)
        #expect(set.isCompleted)
        #expect(abs(set.weight - 135) < 0.000001)
    }

    @Test func kilogramInputAndPreviousValuesRemainPoundsInternally() {
        var set = DraftSet()
        set.changeUnit(to: .kilograms)
        set.weightText = "50"
        #expect(abs(set.weight - 110.2311310925) < 0.000001)
        set.previousReps = 12
        set.previousWeight = 100
        set.usePrevious()
        #expect(abs(set.weight - 100) < 0.000001)
        #expect(set.reps == 12)
        #expect(!set.isCompleted)
    }

    @Test func displayRoundingNeverChangesSavedLoadAndEditingClearsCompletion() {
        var set = DraftSet(reps: 10, weight: 135)
        set.toggleCompletion()
        for _ in 0..<20 {
            set.changeUnit(to: .kilograms)
            #expect(set.weightText == WeightUnit.kilograms.displayValue(135).formatted(.number.grouping(.never).precision(.fractionLength(0...2))))
            set.changeUnit(to: .pounds)
        }
        #expect(set.weight == 135)
        #expect(set.isCompleted)
        set.changeUnit(to: .kilograms)
        set.weightText = "60"
        #expect(!set.isCompleted)
        #expect(abs(set.weight - WeightUnit.kilograms.pounds(from: 60)) < 0.000001)
    }

    @Test func emptyAndInvalidInputsStayInvalidWhenSwitching() {
        var set = DraftSet()
        set.weightText = ""
        set.changeUnit(to: .kilograms)
        #expect(set.weightText.isEmpty)
        #expect(set.validationMessage != nil)
        set.weightText = "invalid"
        set.changeUnit(to: .pounds)
        #expect(set.validationMessage != nil)
    }

    @Test func coachingCopyConvertsTargetsAndChanges() {
        let text = "Reduce by 20 lb → 205 lb × 8 reps"
        #expect(WeightUnit.pounds.coachText(text) == text)
        #expect(WeightUnit.kilograms.coachText(text) == "Reduce by \(WeightUnit.kilograms.weight(20)) → \(WeightUnit.kilograms.weight(205)) × 8 reps")
        #expect(WeightUnit.kilograms.coachText("Log your first session") == "Log your first session")
    }
}
