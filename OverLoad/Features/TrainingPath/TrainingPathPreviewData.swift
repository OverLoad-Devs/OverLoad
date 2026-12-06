import Foundation
import SwiftData

/// Isolated in-memory data for Training Path previews.
@MainActor enum TrainingPathPreviewData {
    static let input = ProfileInput(goal: .muscle, experience: .beginner, daysPerWeek: 3,
                                    equipment: [.dumbbells, .barbell, .bench, .squatRack, .pullUpBar,
                                                .cableMachine, .legPress, .treadmill],
                                    focus: .balanced, trainingDays: [2, 4, 6])

    /// Sample library plus a path started two weeks ago with a few logged sessions.
    static func container() -> ModelContainer {
        let container = SampleData.preview()
        let context = container.mainContext
        do {
            let start = Date.now.addingTimeInterval(-14 * 24 * 60 * 60)
            let repository = TrainingProgressRepository(context: context)
            try repository.createPath(input, now: start)
            let exercises = try context.fetch(FetchDescriptor<Exercise>())
            if let legPress = exercises.first(where: { $0.name == "Leg Press" }) {
                for day in [1, 3, 8, 10] {
                    let session = WorkoutSession(date: start.addingTimeInterval(Double(day) * 24 * 60 * 60), name: "Training Path · Day A")
                    context.insert(session)
                    for index in 0..<3 {
                        session.sets.append(WorkoutSet(exercise: legPress, reps: 10, weight: 180, orderIndex: index))
                    }
                }
            }
            try context.save()
            try repository.sync(sessions: context.fetch(FetchDescriptor<WorkoutSession>()))
        } catch { fatalError("Training Path preview data could not be created: \(error)") }
        return container
    }

    static var dashboard: TrainingDashboard {
        let now = Date.now
        let start = now.addingTimeInterval(-10 * 24 * 60 * 60)
        let dates = [1, 3, 5, 8].map { start.addingTimeInterval(Double($0) * 24 * 60 * 60) }
        return TrainingPathViewModel.dashboard(
            input: input,
            position: PathPosition(level: 0, phase: 1, attempt: 1, phaseStart: start, isComplete: false,
                                   lastRate: 0.92, lastDecision: .advance),
            sessionDates: dates, streaks: ["squat": StreakState(streak: 2, unlockedTier: 0),
                                           "hinge": StreakState(streak: 0, unlockedTier: 1)],
            now: now)
    }
}
