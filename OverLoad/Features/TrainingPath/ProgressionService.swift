import Foundation

enum PhaseStage: Equatable {
    case training(week: Int)
    case recovery
}

enum PhaseDecision: String, Codable, Equatable {
    case advance, repeatPhase, pathComplete
}

/// Phase timing and the 80% advancement rule. Pure; dates are passed in.
enum ProgressionService {
    private static var week: TimeInterval { TrainingPathConfig.secondsPerWeek }

    /// Training weeks plus the recovery week that follows them.
    static var blockLength: TimeInterval {
        Double(TrainingPathConfig.phaseWeeks + TrainingPathConfig.recoveryWeeks) * week
    }

    static func stage(phaseStart: Date, now: Date) -> PhaseStage {
        let index = Int(max(0, now.timeIntervalSince(phaseStart)) / week)
        return index < TrainingPathConfig.phaseWeeks ? .training(week: index + 1) : .recovery
    }

    static func weekRate(sessions: Int, daysPerWeek: Int) -> Double {
        guard daysPerWeek > 0 else { return 0 }
        return min(1, Double(sessions) / Double(daysPerWeek))
    }

    /// Completion rate for each training week of the phase (recovery-week sessions are excluded).
    static func weekRates(sessionDates: [Date], phaseStart: Date, daysPerWeek: Int) -> [Double] {
        (0..<TrainingPathConfig.phaseWeeks).map { index in
            let start = phaseStart.addingTimeInterval(Double(index) * week)
            let end = start.addingTimeInterval(week)
            let count = sessionDates.filter { $0 >= start && $0 < end }.count
            return weekRate(sessions: count, daysPerWeek: daysPerWeek)
        }
    }

    /// The average of all training weeks; used for the end-of-phase decision.
    static func phaseRate(sessionDates: [Date], phaseStart: Date, daysPerWeek: Int) -> Double {
        let rates = weekRates(sessionDates: sessionDates, phaseStart: phaseStart, daysPerWeek: daysPerWeek)
        return rates.reduce(0, +) / Double(rates.count)
    }

    /// The average of the training weeks reached so far, for the dashboard.
    static func currentRate(sessionDates: [Date], phaseStart: Date, daysPerWeek: Int, now: Date) -> Double {
        let rates = weekRates(sessionDates: sessionDates, phaseStart: phaseStart, daysPerWeek: daysPerWeek)
        let reached: Int
        switch stage(phaseStart: phaseStart, now: now) {
        case .training(let week): reached = week
        case .recovery: reached = rates.count
        }
        return rates.prefix(reached).reduce(0, +) / Double(reached)
    }

    static func meetsThreshold(_ rate: Double) -> Bool {
        rate + 1e-9 >= TrainingPathConfig.advanceThreshold
    }

    static func decide(rate: Double, level: Int, phase: Int, path: TrainingPath) -> PhaseDecision {
        guard meetsThreshold(rate) else { return .repeatPhase }
        return next(level: level, phase: phase, path: path) == nil ? .pathComplete : .advance
    }

    /// The position after the given phase, or nil at the end of the path.
    static func next(level: Int, phase: Int, path: TrainingPath) -> (level: Int, phase: Int)? {
        guard path.levels.indices.contains(level) else { return nil }
        if phase + 1 < path.levels[level].phases.count { return (level, phase + 1) }
        if level + 1 < path.levels.count, !path.levels[level + 1].phases.isEmpty { return (level + 1, 0) }
        return nil
    }
}
