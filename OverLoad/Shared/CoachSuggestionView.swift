import SwiftUI
import SwiftData

struct CoachSuggestionView: View {
    @AppStorage("weightUnit") private var unit = WeightUnit.pounds
    let suggestion: Suggestion
    private var badgeColor: Color {
        switch suggestion.status {
        case .progress: return AppTheme.accentText
        case .hold: return AppTheme.secondaryText
        case .plateau: return AppTheme.warning
        case .deload: return .blue
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(unit.weight(suggestion.weight)) × \(suggestion.reps) reps").font(.headline)
                Spacer()
                Text(suggestion.status.rawValue.capitalized)
                    .font(.caption.bold())
                    .padding(6)
                    .background(badgeColor.opacity(0.12), in: Capsule())
            }
            Text(unit.coachText(suggestion.reason)).font(.caption).foregroundStyle(AppTheme.secondaryText)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Coach statuses") {
    VStack(spacing: 24) {
        CoachSuggestionView(suggestion: Suggestion(weight: 105, reps: 8, status: .progress,
                                                  reason: "Every set reached 12 reps; add 5 lb."))
        CoachSuggestionView(suggestion: Suggestion(weight: 185, reps: 12, status: .hold,
                                                  reason: "Keep the load and aim for one more rep."))
        CoachSuggestionView(suggestion: Suggestion(weight: 135, reps: 11, status: .plateau,
                                                  reason: "Best set volume has not increased over three sessions."))
        CoachSuggestionView(suggestion: Suggestion(weight: 205, reps: 8, status: .deload,
                                                  reason: "Top set below 8 reps twice; reduce by 20 lb."))
    }.padding().modelContainer(SampleData.preview())
}
