import SwiftUI
import SwiftData

struct ExercisePickerView: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var equipment: ExerciseEquipment?

    private var filteredExercises: [Exercise] {
        WorkoutViewModel.matchingExercises(exercises, search: search, equipment: equipment)
    }
    let selectedIDs: Set<UUID>
    let onSelect: (Exercise) -> Void

    var body: some View {
        NavigationStack {
            AppList {
                Section {
                    Picker("Equipment", selection: $equipment) {
                        Text("All equipment").tag(nil as ExerciseEquipment?)
                        ForEach(ExerciseEquipment.allCases) { category in
                            Text(category.title).tag(Optional(category))
                        }
                    }.pickerStyle(.menu)
                }
                Section("\(filteredExercises.count) exercises") {
                    ForEach(filteredExercises) { exercise in
                        Button {
                            onSelect(exercise)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(exercise.name).foregroundStyle(AppTheme.text)
                                    Text([exercise.primary.rawValue.capitalized,
                                          ExerciseLibrary.equipment(for: exercise.name)?.title]
                                        .compactMap { $0 }.joined(separator: " · "))
                                        .font(.caption).foregroundStyle(AppTheme.secondaryText)
                                }
                                Spacer()
                                if selectedIDs.contains(exercise.id) {
                                    Label("Added", systemImage: "checkmark.circle.fill").font(.caption)
                                } else {
                                    Image(systemName: "plus.circle")
                                }
                            }.padding(.vertical, 4)
                        }.disabled(selectedIDs.contains(exercise.id))
                    }
                    if filteredExercises.isEmpty {
                        ContentUnavailableView.search(text: search)
                            .listRowBackground(Color.clear)
                    }
                }
            }
            .searchable(text: $search, prompt: "Exercise, muscle, or equipment")
            .navigationTitle("Pick Exercise")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
        }
    }
}

#Preview {
    ExercisePickerView(selectedIDs: [], onSelect: { _ in }).modelContainer(SampleData.preview())
}
