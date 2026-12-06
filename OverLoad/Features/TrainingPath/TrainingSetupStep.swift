import Foundation

/// The three screens of Training Path setup, in order.
enum TrainingSetupStep: Int, CaseIterable, Identifiable {
    case goal, availability, equipment

    var id: Int { rawValue }
    var number: Int { rawValue + 1 }
    static var count: Int { allCases.count }

    /// Short name for the progress indicator.
    var title: String {
        switch self {
        case .goal: return "Your goal"
        case .availability: return "Weekly availability"
        case .equipment: return "Available equipment"
        }
    }

    var heading: String {
        switch self {
        case .goal: return "What are you training for?"
        case .availability: return "When can you train?"
        case .equipment: return "What's in your gym?"
        }
    }

    var subtitle: String {
        switch self {
        case .goal: return "Your goal sets the reps and sets in every workout."
        case .availability: return "Tap the days you're free. Your plan fits around them."
        case .equipment: return "Tap the equipment you can use. Your exercises are chosen to match."
        }
    }
}
