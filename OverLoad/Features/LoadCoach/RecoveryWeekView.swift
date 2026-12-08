import SwiftUI
import SwiftData

struct RecoveryWeekView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var exercises: [Exercise]

    let suggestion: RecoveryWeekSuggestion
    @State private var startDate: Date
    @State private var accepted = false
    @State private var errorMessage: String?

    private var draft: RecoveryWeekPlanDraft {
        RecoveryWeekPlanService.preview(for: suggestion, startDate: startDate)
    }

    init(suggestion: RecoveryWeekSuggestion) {
        self.suggestion = suggestion
        _startDate = State(initialValue: Self.nextMonday(after: .now))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("You missed your target reps on multiple exercises during the same week. A lighter week can help you recover before building again.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                } header: {
                    Text("Recovery recommended")
                }

                Section("Recovery week") {
                    DatePicker(
                        "Start date",
                        selection: $startDate,
                        in: Date.now...,
                        displayedComponents: .date
                    )
                    Text("\(draft.startDate.formatted(date: .abbreviated, time: .omitted)) – \(draft.endDate.addingTimeInterval(-1).formatted(date: .abbreviated, time: .omitted))")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }

                Section("Reduced plan") {
                    ForEach(draft.exercises) { exercise in
                        RecoveryExerciseRow(exercise: exercise)
                    }
                }

                Section {
                    if accepted {
                        Label("Recovery week scheduled", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(AppTheme.accentText)
                    } else {
                        Button("Confirm Recovery Week") {
                            accept(draft)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } footer: {
                    Text("Your previous workout history will not be changed.")
                }
            }
            .navigationTitle("Plan Recovery Week")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(accepted ? "Done" : "Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Could Not Save Recovery Week", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "Please try again.")
            }
        }
    }

    private func accept(_ draft: RecoveryWeekPlanDraft) {
        let exercisesByID = Dictionary(uniqueKeysWithValues: exercises.map { ($0.id, $0) })
        do {
            _ = try RecoveryWeekPlanService.accept(
                draft,
                exercisesByID: exercisesByID,
                in: modelContext
            )
            accepted = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private static func nextMonday(after date: Date) -> Date {
        let calendar = Calendar(identifier: .iso8601)
        return calendar.nextDate(
            after: date,
            matching: DateComponents(weekday: 2),
            matchingPolicy: .nextTimePreservingSmallerComponents
        ) ?? date
    }
}

private struct RecoveryExerciseRow: View {
    let exercise: RecoveryWeekExerciseDraft

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(exercise.exerciseName)
                .font(.headline)
            Text("\(exercise.recommendedWeight.formatted()) lb × \(exercise.targetReps) reps × \(exercise.setCount) sets")
                .font(.subheadline)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    LoadCoachView().modelContainer(SampleData.preview())
}
