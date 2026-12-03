import SwiftUI
import SwiftData

struct WorkoutCoachReviewCard: View {
    @AppStorage("weightUnit") private var unit = WeightUnit.pounds
    let review: WorkoutCoachReview

    private var recap: String {
        let counts = "\(review.setCount) sets · \(review.advice.count) exercises · \(unit.volume(review.volume))"
        guard let duration = review.duration else { return counts }
        return counts + " · " + WorkoutDuration.formatted(duration)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(review.name).font(.title3.bold())
                Text(review.lastDate, format: .dateTime.month().day().hour().minute())
                    .font(.caption).foregroundStyle(AppTheme.secondaryText)
            }
            Text(recap).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                Text(review.headline).font(.headline)
                Text(review.summary).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
            }
            VStack(alignment: .leading, spacing: 12) {
                Text("Next time").font(.caption.bold()).foregroundStyle(AppTheme.secondaryText)
                ForEach(review.priorityAdvice) { advice in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(advice.name).font(.subheadline.bold())
                        Text(unit.coachText(advice.action)).font(.subheadline)
                    }
                }
            }
            DisclosureGroup("Full plan and reasons") {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(review.advice) { advice in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(advice.name).font(.subheadline.bold())
                            Text(unit.coachText(advice.action)).font(.subheadline)
                            Text(unit.coachText(advice.suggestion.reason)).font(.caption).foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                    Text("Based on \(review.sessionCount) saved \(review.sessionCount == 1 ? "session" : "sessions") of this workout. Targets are suggestions; your logged sets are unchanged.")
                        .font(.caption).foregroundStyle(AppTheme.secondaryText)
                }.padding(.top, 10)
            }.font(.subheadline)
        }.padding(.vertical, 8)
    }
}

#Preview {
    let container = SampleData.preview()
    let sessions = try! container.mainContext.fetch(FetchDescriptor<WorkoutSession>())
    let reviews = LoadCoachViewModel.workoutReviews(sessions: sessions)
    return AppList {
        if let review = reviews.first { WorkoutCoachReviewCard(review: review) }
    }.modelContainer(container)
}
