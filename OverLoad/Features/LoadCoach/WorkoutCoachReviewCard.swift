import SwiftUI
import SwiftData

struct WorkoutCoachReviewCard: View {
    @AppStorage("weightUnit") private var unit = WeightUnit.pounds
    @State private var selectedAdvice: WorkoutExerciseAdvice?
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
                Text(unit.coachText(review.summary)).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
            }
            VStack(alignment: .leading, spacing: 12) {
                Text("Your next workout").font(.caption.bold()).foregroundStyle(AppTheme.secondaryText)
                ForEach(review.advice) { advice in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(advice.name).font(.subheadline.bold())
                        Text(unit.coachText(advice.action)).font(.subheadline)
                        if advice.suggestion.status == .plateau {
                            Button("Update", systemImage: "arrow.triangle.2.circlepath") {
                                selectedAdvice = advice
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
            }
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(review.advice) { advice in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(advice.name).font(.subheadline.bold())
                            Text(unit.coachText(advice.action)).font(.subheadline)
                            Text(unit.coachText(advice.suggestion.reason)).font(.caption).foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                    Text("Based on \(review.sessionCount) saved \(review.sessionCount == 1 ? "session" : "sessions") of this workout.")
                        .font(.caption).foregroundStyle(AppTheme.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
            } label: {
                Text("Full plan and reasons")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.subheadline)
        }
        .lineLimit(nil)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
        .sheet(item: $selectedAdvice) { advice in
            PlateauPlanView(workoutName: review.name, advice: advice)
        }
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
