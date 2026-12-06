import SwiftUI
import SwiftData

/// Step 1: a goal card grid, then experience and focus.
struct SetupGoalStepView: View {
    @Bindable var model: TrainingPathViewModel
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                SetupStepHeader(step: .goal)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(FitnessGoal.allCases) { goal in
                        GoalCard(goal: goal, isSelected: model.selectedGoal == goal) { model.selectGoal(goal) }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Experience").font(.headline)
                    Picker("Experience", selection: $model.experience) {
                        ForEach(TrainingExperience.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Text(model.experience.summary).font(.footnote).foregroundStyle(AppTheme.secondaryText)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Training focus").font(.headline)
                    Picker("Training focus", selection: $model.focus) {
                        ForEach(TrainingFocus.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Text(model.focus.summary).font(.footnote).foregroundStyle(AppTheme.secondaryText)
                }
            }
            .padding()
        }
        .sensoryFeedback(.selection, trigger: model.selectedGoal)
    }
}

private struct GoalCard: View {
    let goal: FitnessGoal
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    Image(systemName: goal.symbol)
                        .font(.title2)
                        .foregroundStyle(isSelected ? AppTheme.onAccent : AppTheme.accentText)
                        .frame(width: 46, height: 46)
                        .background(isSelected ? AppTheme.accentFill : AppTheme.accentText.opacity(0.14), in: Circle())
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(isSelected ? AppTheme.accentText : AppTheme.secondaryText)
                }
                Text(goal.title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.text)
                    .multilineTextAlignment(.leading)
                Text(goal.summary)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(isSelected ? AppTheme.accentText : AppTheme.secondaryText.opacity(0.15),
                                  lineWidth: isSelected ? 2 : 1)
            }
            .scaleEffect(isSelected ? 1 : 0.97)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview("Goal step") {
    let model = TrainingPathViewModel()
    model.selectGoal(.muscle)
    return SetupGoalStepView(model: model)
        .appTheme()
        .modelContainer(SampleData.preview())
}
