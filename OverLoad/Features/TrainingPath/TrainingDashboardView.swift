import SwiftUI
import SwiftData

struct TrainingDashboardView: View {
    let dashboard: TrainingDashboard

    var body: some View {
        AppList {
            Section {
                HStack(spacing: 12) {
                    StatCard(title: "Level \(dashboard.levelNumber) of \(dashboard.levelCount)", value: dashboard.levelName)
                    StatCard(title: "Phase", value: "\(dashboard.phaseNumber) of \(dashboard.phaseCount)")
                }
                HStack(spacing: 12) {
                    StatCard(title: "This phase", value: dashboard.stageText)
                    StatCard(title: "Completion", value: TrainingPathViewModel.percent(dashboard.phaseRate))
                }
                if dashboard.attempt > 1 {
                    Label("Attempt \(dashboard.attempt) at this phase", systemImage: "arrow.counterclockwise")
                        .font(.subheadline)
                }
            }
            .listRowSeparator(.hidden)

            Section("Next milestone") {
                VStack(alignment: .leading, spacing: 8) {
                    Text(dashboard.milestoneText).font(.headline)
                    ProgressView(value: dashboard.milestoneProgress)
                        .accessibilityLabel("Path progress")
                        .accessibilityValue(TrainingPathViewModel.percent(dashboard.milestoneProgress))
                    Text(dashboard.requirementText).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                    if let last = dashboard.lastResultText {
                        Text(last).font(.caption).foregroundStyle(AppTheme.secondaryText)
                    }
                }
                .padding(.vertical, 4)
            }

            Section {
                ForEach(dashboard.workouts, id: \.title) { workout in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(TrainingProgressRepository.templateName(workout)).font(.headline)
                        ForEach(workout.exercises, id: \.ladderID) { exercise in
                            Text("\(exercise.exerciseName): \(exercise.setCount) × \(exercise.targetReps) reps")
                                .font(.subheadline)
                        }
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("This phase's workouts")
            } footer: {
                Text("Start these from the Workout tab. They update automatically when you advance or unlock a variation.")
            }

            Section("Exercise variations") {
                ForEach(dashboard.ladders) { ladder in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(ladder.title).font(.headline)
                        if let alternative = ladder.alternativeName {
                            Label(alternative, systemImage: "figure.strengthtraining.traditional")
                                .font(.subheadline.weight(.semibold))
                                .accessibilityLabel("\(alternative), current alternative for your equipment")
                        }
                        ForEach(ladder.tiers) { tier in
                            Label(tier.name, systemImage: symbol(for: tier))
                                .font(.subheadline)
                                .fontWeight(tier.isActive ? .semibold : .regular)
                                .foregroundStyle(tier.isAvailable ? AppTheme.text : AppTheme.secondaryText)
                                .accessibilityLabel("\(tier.name), \(state(for: tier))")
                        }
                        if ladder.hasNextTier {
                            ProgressView(value: Double(ladder.streak), total: Double(ladder.streakGoal))
                        }
                        Text(ladder.streakText).font(.caption).foregroundStyle(AppTheme.secondaryText)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private func symbol(for tier: TierStatus) -> String {
        if !tier.isAvailable { return "nosign" }
        if tier.isActive { return "figure.strengthtraining.traditional" }
        return tier.isUnlocked ? "lock.open" : "lock"
    }

    private func state(for tier: TierStatus) -> String {
        if !tier.isAvailable { return "needs equipment you don't have" }
        if tier.isActive { return "current" }
        return tier.isUnlocked ? "unlocked" : "locked"
    }
}

#Preview {
    NavigationStack { TrainingDashboardView(dashboard: TrainingPathPreviewData.dashboard) }
        .modelContainer(SampleData.preview())
}
