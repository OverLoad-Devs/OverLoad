import Foundation

struct RecoverySetRecord {
    let exerciseID: UUID
    let exerciseName: String
    let reps: Int
    let targetReps: Int
    let weight: Double
    let date: Date
}

struct RecoveryExerciseSuggestion: Identifiable {
    let id: UUID
    let exerciseName: String
    let currentWeight: Double
    let currentSetCount: Int
    let targetReps: Int
    let missedReps: Int
}

struct RecoveryWeekSuggestion: Identifiable {
    let weekStart: Date
    let weekEnd: Date
    let exercises: [RecoveryExerciseSuggestion]

    var id: Date { weekStart }
}

enum RecoveryWeekEngine {
    static func suggestion(
        for sessions: [[RecoverySetRecord]],
        calendar: Calendar = Calendar(identifier: .iso8601)
    ) -> RecoveryWeekSuggestion? {
        let validSessions = sessions
            .filter { !$0.isEmpty }
            .sorted {
                guard let lhs = $0.map(\.date).min(), let rhs = $1.map(\.date).min() else { return false }
                return lhs < rhs
            }

        let grouped = Dictionary(grouping: validSessions.flatMap { $0 }) { record in
            calendar.dateInterval(of: .weekOfYear, for: record.date)?.start
        }

        let eligibleWeeks = grouped.compactMap { weekStart, records -> RecoveryWeekSuggestion? in
            guard let weekStart, let interval = calendar.dateInterval(of: .weekOfYear, for: weekStart) else {
                return nil
            }

            let byExercise = Dictionary(grouping: records) { $0.exerciseID }
            let missed = byExercise.compactMap { exerciseID, exerciseRecords -> RecoveryExerciseSuggestion? in
                let valid = exerciseRecords.filter {
                    $0.reps > 0 && $0.targetReps > 0 && $0.weight >= 0 && $0.weight.isFinite
                }
                guard let missedSet = valid.first(where: { $0.reps < $0.targetReps }),
                      let latestDate = valid.map(\.date).max() else {
                    return nil
                }

                let latestRecords = valid.filter { $0.date == latestDate }
                let currentWeight = latestRecords.map(\.weight).max() ?? missedSet.weight
                let currentSetCount = max(1, latestRecords.count)
                return RecoveryExerciseSuggestion(
                    id: exerciseID,
                    exerciseName: missedSet.exerciseName,
                    currentWeight: currentWeight,
                    currentSetCount: currentSetCount,
                    targetReps: missedSet.targetReps,
                    missedReps: missedSet.reps
                )
            }
            .sorted { $0.exerciseName < $1.exerciseName }

            guard missed.count >= 2 else { return nil }
            return RecoveryWeekSuggestion(
                weekStart: interval.start,
                weekEnd: interval.end,
                exercises: missed
            )
        }

        return eligibleWeeks.max { $0.weekStart < $1.weekStart }
    }
}
