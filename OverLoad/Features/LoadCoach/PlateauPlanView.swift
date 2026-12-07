import SwiftUI
import SwiftData

struct PlateauPlanView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let workoutName: String
    let advice: WorkoutExerciseAdvice
    @State private var accepted = false
    @State private var errorMessage: String?

    private var draft: LoadCoachPlanDraft? {
        LoadCoachPlanService.preview(for: advice, workoutName: workoutName)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let draft {
                    List {
                        Section {
                            Text(draft.exerciseName)
                                .font(.headline)
                            Text(draft.explanation)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                        } header: {
                            Text("Possible plateau")
                        }

                        Section("Two-week plan") {
                            ForEach(draft.weeks) { week in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Week \(week.weekNumber)")
                                        .font(.headline)
                                    Text("\(week.recommendedWeight.formatted()) lb × \(week.targetReps) reps × \(week.setCount) sets")
                                        .font(.subheadline)
                                }
                                .padding(.vertical, 4)
                            }
                        }

                        Section {
                            if accepted {
                                Label("Plan accepted", systemImage: "checkmark.circle.fill")
                                    .foregroundStyle(AppTheme.accentText)
                            } else {
                                Button("Accept Plan") {
                                    accept(draft)
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        } footer: {
                            Text("Your previous workout history will not be changed.")
                        }
                    }
                } else {
                    ContentUnavailableView(
                        "Plan unavailable",
                        systemImage: "exclamationmark.triangle",
                        description: Text("This plateau recommendation is no longer available.")
                    )
                }
            }
            .navigationTitle("Update Plan")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(accepted ? "Done" : "Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Could Not Save Plan", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "Please try again.")
            }
        }
    }

    private func accept(_ draft: LoadCoachPlanDraft) {
        do {
            _ = try LoadCoachPlanService.accept(draft, in: modelContext)
            accepted = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    LoadCoachView().modelContainer(SampleData.preview())
}
