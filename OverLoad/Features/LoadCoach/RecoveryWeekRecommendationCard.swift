import SwiftUI

struct RecoveryWeekRecommendationCard: View {
    let suggestion: RecoveryWeekSuggestion
    let onPlan: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Recovery week recommended", systemImage: "bed.double")
                .font(.headline)
            Text("You missed target reps on \(suggestion.exercises.count) exercises this week. Review a lighter seven-day plan.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
            Button("Plan", systemImage: "calendar.badge.clock", action: onPlan)
                .buttonStyle(.borderedProminent)
        }
        .padding(.vertical, 8)
    }
}
