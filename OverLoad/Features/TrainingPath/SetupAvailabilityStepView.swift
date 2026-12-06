import SwiftUI
import SwiftData

/// Step 2: a week calendar. Tap days to mark them available; each selected day shows the
/// workout it would suggest.
struct SetupAvailabilityStepView: View {
    @Bindable var model: TrainingPathViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SetupStepHeader(step: .availability)

                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Label("Your week", systemImage: "calendar").font(.headline)
                        Spacer()
                        Text("\(model.trainingDays.count) of 7 days")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .contentTransition(.numericText())
                    }
                    let rotation = model.rotation
                    HStack(spacing: 6) {
                        ForEach(model.weekdays) { day in
                            DayTile(day: day, isSelected: model.isTrainingDay(day.weekday), workout: rotation[day.weekday]) {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { model.toggleDay(day.weekday) }
                            }
                        }
                    }
                    Text(model.availabilitySummary)
                        .font(.subheadline)
                        .foregroundStyle(model.isComplete(.availability) ? AppTheme.text : AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding()
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16))

                Label("Leave a rest day between sessions when you can. Recovery is when you get stronger.",
                      systemImage: "lightbulb")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            .padding()
        }
        .sensoryFeedback(.selection, trigger: model.trainingDays)
    }
}

private struct DayTile: View {
    let day: WeekdayOption
    let isSelected: Bool
    /// The suggested workout for a selected day, such as "Day A" or "Flex".
    let workout: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(day.shortName.uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(isSelected ? AppTheme.text : AppTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                ZStack {
                    Circle().fill(isSelected ? AppTheme.accentFill : AppTheme.background)
                    Circle().strokeBorder(isSelected ? Color.clear : AppTheme.secondaryText.opacity(0.35), lineWidth: 1)
                    Image(systemName: isSelected ? "checkmark" : "plus")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(isSelected ? AppTheme.onAccent : AppTheme.secondaryText)
                }
                .frame(width: 34, height: 34)
                .scaleEffect(isSelected ? 1.08 : 1)
                Text(workout.map(TrainingPathViewModel.shortRotationLabel) ?? " ")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(workout == TrainingPathViewModel.flexLabel ? AppTheme.secondaryText : AppTheme.accentText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? AppTheme.accentText.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 12))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.fullName)
        .accessibilityValue(accessibilityValue)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var accessibilityValue: String {
        guard isSelected else { return "Not available" }
        guard let workout else { return "Available" }
        return workout == TrainingPathViewModel.flexLabel ? "Available, flexible day" : "Available, \(workout)"
    }
}

#Preview("Availability step") {
    let model = TrainingPathViewModel()
    for weekday in [2, 4, 6] { model.toggleDay(weekday) }
    return SetupAvailabilityStepView(model: model)
        .appTheme()
        .modelContainer(SampleData.preview())
}
