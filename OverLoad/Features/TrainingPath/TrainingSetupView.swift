import SwiftUI
import SwiftData

struct TrainingSetupView: View {
    @Bindable var model: TrainingPathViewModel
    let onCreate: () -> Void

    var body: some View {
        AppForm {
            Section("Goal") {
                Picker("Fitness goal", selection: $model.goal) {
                    ForEach(FitnessGoal.allCases) { Text($0.title).tag($0) }
                }
                Picker("Experience", selection: $model.experience) {
                    ForEach(TrainingExperience.allCases) { Text($0.title).tag($0) }
                }
                Picker("Training focus", selection: $model.focus) {
                    ForEach(TrainingFocus.allCases) { Text($0.title).tag($0) }
                }
            }
            Section {
                Stepper("\(model.daysPerWeek) days per week", value: $model.daysPerWeek,
                        in: TrainingPathConfig.daysPerWeek)
            } header: {
                Text("Weekly availability")
            } footer: {
                Text("Your completion rate compares workouts you save each week with this number.")
            }
            Section {
                ForEach(TrainingEquipment.allCases) { item in
                    Toggle(item.title, isOn: Binding(get: { model.isSelected(item) },
                                                     set: { model.setEquipment(item, selected: $0) }))
                        .disabled(item == .bodyweight)
                }
            } header: {
                Text("Available equipment")
            } footer: {
                Text("Exercises that need equipment you don't have are left out of your path.")
            }
            Section {
                Button(model.hasProfile ? "Update Training Path" : "Create Training Path", action: onCreate)
                    .buttonStyle(AccentButtonStyle())
                    .disabled(!model.canCreate)
                if model.hasProfile {
                    Button("Cancel", role: .cancel) { model.cancelChangePlan() }
                }
            } footer: {
                if model.hasProfile {
                    Text("Updating restarts phase timing at Level 1. Unlocked exercise variations are kept.")
                }
            }
        }
    }
}

#Preview {
    NavigationStack { TrainingSetupView(model: TrainingPathViewModel()) {} }
        .modelContainer(SampleData.preview())
}
