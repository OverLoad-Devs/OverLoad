import SwiftUI
import SwiftData

struct LoadCoachView: View {
    @Query(sort: \WorkoutTemplate.name) private var templates: [WorkoutTemplate]
    @Query(sort: \WorkoutSession.date) private var sessions: [WorkoutSession]
    @Query(sort: \RecoveryWeekPlan.startDate, order: .reverse) private var recoveryPlans: [RecoveryWeekPlan]
    @State private var selectedRecoverySuggestion: RecoveryWeekSuggestion?

    private var reviews: [WorkoutCoachReview] { LoadCoachViewModel.workoutReviews(sessions: sessions) }
    private var awaitingReview: [WorkoutTemplate] {
        LoadCoachViewModel.templatesAwaitingReview(templates, reviews: reviews)
    }
    private var recoverySuggestion: RecoveryWeekSuggestion? {
        guard let suggestion = LoadCoachViewModel.recoverySuggestion(sessions: sessions) else { return nil }
        let alreadyPlanned = recoveryPlans.contains { $0.sourceWeekStart == suggestion.weekStart }
        return alreadyPlanned ? nil : suggestion
    }

    var body: some View {
        NavigationStack {
            AppList {
                if let recoverySuggestion {
                    Section {
                        RecoveryWeekRecommendationCard(suggestion: recoverySuggestion) {
                            selectedRecoverySuggestion = recoverySuggestion
                        }
                    }
                }

                if reviews.isEmpty {
                    Section {
                        ContentUnavailableView("Your coach starts with a workout", systemImage: "dumbbell",
                                               description: Text("Finish a session in Workout to get a recap and a plan for next time."))
                    }
                } else {
                    ForEach(reviews) { review in
                        Section { WorkoutCoachReviewCard(review: review) }
                    }
                }
                if !awaitingReview.isEmpty {
                    Section("Ready for your first review") {
                        ForEach(awaitingReview) { template in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(template.name).font(.headline)
                                Text("Log this workout once to get your next-session coaching summary.")
                                    .font(.caption).foregroundStyle(AppTheme.secondaryText)
                            }.padding(.vertical, 4)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Load Coach")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { SettingsButton() }
            }
            .sheet(item: $selectedRecoverySuggestion) { suggestion in
                RecoveryWeekView(suggestion: suggestion)
            }
        }
    }
}

#Preview { LoadCoachView().modelContainer(SampleData.preview()) }
