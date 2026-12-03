import Foundation

/// Equipment and variation ladders for the original 15 progression-ladder exercises, matched by name.
enum ExerciseCatalog {
    static let equipment: [String: TrainingEquipment] = [
        "Bench Press": .barbell, "Squat": .barbell, "Deadlift": .barbell, "Overhead Press": .barbell,
        "Barbell Row": .barbell, "Pull-up": .bodyweight, "Lat Pulldown": .machines,
        "Dumbbell Curl": .dumbbells, "Triceps Pushdown": .machines, "Leg Press": .machines,
        "Romanian Deadlift": .barbell, "Hip Thrust": .barbell, "Calf Raise": .bodyweight,
        "Lateral Raise": .dumbbells, "Cable Crunch": .machines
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

    static func ladder(_ id: String) -> VariationLadder? { ladders.first { $0.id == id } }

    static func availableTiers(_ ladder: VariationLadder, equipment: Set<TrainingEquipment>) -> [Int] {
        ladder.tiers.indices.filter { index in
            guard let needed = Self.equipment[ladder.tiers[index]] else { return false }
            return equipment.contains(needed)
        }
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
}
