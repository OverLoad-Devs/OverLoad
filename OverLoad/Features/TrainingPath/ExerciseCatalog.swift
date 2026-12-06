import Foundation

/// Equipment requirements, variation ladders and equipment alternatives, matched by exercise name.
/// Ladders use only the original 15 curated exercises; alternatives stand in when a ladder has no
/// tier the user's equipment allows.
enum ExerciseCatalog {
    /// Every item an exercise needs. An empty set means no equipment.
    static let requirements: [String: Set<TrainingEquipment>] = [
        // Ladder exercises
        "Bench Press": [.barbell, .bench], "Squat": [.barbell, .squatRack], "Deadlift": [.barbell],
        "Overhead Press": [.barbell], "Barbell Row": [.barbell], "Pull-up": [.pullUpBar],
        "Lat Pulldown": [.cableMachine], "Dumbbell Curl": [.dumbbells], "Triceps Pushdown": [.cableMachine],
        "Leg Press": [.legPress], "Romanian Deadlift": [.barbell], "Hip Thrust": [.barbell, .bench],
        "Calf Raise": [], "Lateral Raise": [.dumbbells], "Cable Crunch": [.cableMachine],
        // Alternatives
        "Goblet Squat": [.dumbbells], "Bodyweight Squat": [],
        "Dumbbell Romanian Deadlift": [.dumbbells], "Glute Bridge": [],
        "Dumbbell Bench Press": [.dumbbells, .bench], "Push-up": [],
        "Dumbbell Shoulder Press": [.dumbbells],
        "Single-Arm Dumbbell Row": [.dumbbells], "Inverted Row": [],
        "Dumbbell Triceps Extension": [.dumbbells], "Crunch": []
    ]

    static let ladders: [VariationLadder] = [
        VariationLadder(id: "squat", title: "Squat", tiers: ["Leg Press", "Squat"]),
        VariationLadder(id: "hinge", title: "Hinge", tiers: ["Hip Thrust", "Romanian Deadlift", "Deadlift"]),
        VariationLadder(id: "horizontalPush", title: "Horizontal push", tiers: ["Bench Press"]),
        VariationLadder(id: "verticalPush", title: "Vertical push", tiers: ["Overhead Press"]),
        VariationLadder(id: "horizontalPull", title: "Horizontal pull", tiers: ["Barbell Row"]),
        VariationLadder(id: "verticalPull", title: "Vertical pull", tiers: ["Lat Pulldown", "Pull-up"]),
        VariationLadder(id: "shoulders", title: "Shoulders", tiers: ["Lateral Raise"]),
        VariationLadder(id: "biceps", title: "Biceps", tiers: ["Dumbbell Curl"]),
        VariationLadder(id: "triceps", title: "Triceps", tiers: ["Triceps Pushdown"]),
        VariationLadder(id: "calves", title: "Calves", tiers: ["Calf Raise"]),
        VariationLadder(id: "core", title: "Core", tiers: ["Cable Crunch"])
    ]

    /// Library exercises that train a ladder's movement with less equipment, most preferred first.
    /// They are not tiers: they never build streaks or unlock anything.
    static let alternatives: [String: [String]] = [
        "squat": ["Goblet Squat", "Bodyweight Squat"],
        "hinge": ["Dumbbell Romanian Deadlift", "Glute Bridge"],
        "horizontalPush": ["Dumbbell Bench Press", "Push-up"],
        "verticalPush": ["Dumbbell Shoulder Press"],
        "horizontalPull": ["Single-Arm Dumbbell Row", "Inverted Row"],
        "triceps": ["Dumbbell Triceps Extension"],
        "core": ["Crunch"]
    ]

    static func ladder(_ id: String) -> VariationLadder? { ladders.first { $0.id == id } }

    /// Whether the user has every item the named exercise needs. Unknown names are unavailable.
    static func isAvailable(_ exerciseName: String, equipment: Set<TrainingEquipment>) -> Bool {
        guard let needed = requirements[exerciseName] else { return false }
        return needed.isSubset(of: equipment)
    }

    static func availableTiers(_ ladder: VariationLadder, equipment: Set<TrainingEquipment>) -> [Int] {
        ladder.tiers.indices.filter { isAvailable(ladder.tiers[$0], equipment: equipment) }
    }

    /// The tier the user trains now: the hardest available tier they have unlocked, or the
    /// easiest available tier when none of the unlocked ones fit their equipment.
    static func activeTier(_ ladder: VariationLadder, equipment: Set<TrainingEquipment>, unlocked: Int) -> Int? {
        let available = availableTiers(ladder, equipment: equipment)
        return available.last { $0 <= unlocked } ?? available.first
    }

    /// The next harder tier the user's equipment allows, if any.
    static func nextTier(_ ladder: VariationLadder, equipment: Set<TrainingEquipment>, after tier: Int) -> Int? {
        availableTiers(ladder, equipment: equipment).first { $0 > tier }
    }

    /// The preferred alternative the user's equipment allows, for when no ladder tier fits.
    static func alternative(for ladder: VariationLadder, equipment: Set<TrainingEquipment>) -> String? {
        alternatives[ladder.id]?.first { isAvailable($0, equipment: equipment) }
    }
}
