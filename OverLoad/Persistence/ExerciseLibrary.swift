import Foundation
import SwiftData

enum ExerciseEquipment: String, CaseIterable, Identifiable {
    case machine, cable, dumbbell, barbell, bodyweight
    var id: String { rawValue }
    var title: String {
        switch self {
        case .machine: return "Machines"
        case .cable: return "Cables"
        case .dumbbell: return "Dumbbells"
        case .barbell: return "Barbells"
        case .bodyweight: return "Bodyweight"
        }
    }
}

struct LibraryExercise {
    let name: String
    let primary: MuscleGroup
    let secondary: [MuscleGroup]
    let equipment: ExerciseEquipment
}

/// Manual workout library; Training Path keeps its own curated variation ladders.
enum ExerciseLibrary {
    static let definitions: [LibraryExercise] = [
        LibraryExercise(name: "Bench Press", primary: .chest, secondary: [.triceps, .shoulders], equipment: .barbell),
        LibraryExercise(name: "Squat", primary: .quads, secondary: [.glutes, .core], equipment: .barbell),
        LibraryExercise(name: "Deadlift", primary: .hamstrings, secondary: [.glutes, .back], equipment: .barbell),
        LibraryExercise(name: "Overhead Press", primary: .shoulders, secondary: [.triceps], equipment: .barbell),
        LibraryExercise(name: "Barbell Row", primary: .back, secondary: [.biceps], equipment: .barbell),
        LibraryExercise(name: "Pull-up", primary: .back, secondary: [.biceps], equipment: .bodyweight),
        LibraryExercise(name: "Lat Pulldown", primary: .back, secondary: [.biceps], equipment: .machine),
        LibraryExercise(name: "Dumbbell Curl", primary: .biceps, secondary: [], equipment: .dumbbell),
        LibraryExercise(name: "Triceps Pushdown", primary: .triceps, secondary: [], equipment: .cable),
        LibraryExercise(name: "Leg Press", primary: .quads, secondary: [.glutes], equipment: .machine),
        LibraryExercise(name: "Romanian Deadlift", primary: .hamstrings, secondary: [.glutes], equipment: .barbell),
        LibraryExercise(name: "Hip Thrust", primary: .glutes, secondary: [], equipment: .barbell),
        LibraryExercise(name: "Calf Raise", primary: .calves, secondary: [], equipment: .bodyweight),
        LibraryExercise(name: "Lateral Raise", primary: .shoulders, secondary: [], equipment: .dumbbell),
        LibraryExercise(name: "Cable Crunch", primary: .core, secondary: [], equipment: .cable),
        LibraryExercise(name: "Machine Chest Press", primary: .chest, secondary: [.triceps, .shoulders], equipment: .machine),
        LibraryExercise(name: "Incline Machine Chest Press", primary: .chest, secondary: [.triceps, .shoulders], equipment: .machine),
        LibraryExercise(name: "Pec Deck", primary: .chest, secondary: [], equipment: .machine),
        LibraryExercise(name: "Machine Shoulder Press", primary: .shoulders, secondary: [.triceps], equipment: .machine),
        LibraryExercise(name: "Machine Lateral Raise", primary: .shoulders, secondary: [], equipment: .machine),
        LibraryExercise(name: "Reverse Pec Deck", primary: .shoulders, secondary: [.back], equipment: .machine),
        LibraryExercise(name: "Chest-Supported Machine Row", primary: .back, secondary: [.biceps], equipment: .machine),
        LibraryExercise(name: "Machine High Row", primary: .back, secondary: [.biceps], equipment: .machine),
        LibraryExercise(name: "Machine Pullover", primary: .back, secondary: [], equipment: .machine),
        LibraryExercise(name: "Machine Preacher Curl", primary: .biceps, secondary: [], equipment: .machine),
        LibraryExercise(name: "Machine Triceps Extension", primary: .triceps, secondary: [], equipment: .machine),
        LibraryExercise(name: "Hack Squat", primary: .quads, secondary: [.glutes], equipment: .machine),
        LibraryExercise(name: "Leg Extension", primary: .quads, secondary: [], equipment: .machine),
        LibraryExercise(name: "Seated Leg Curl", primary: .hamstrings, secondary: [], equipment: .machine),
        LibraryExercise(name: "Lying Leg Curl", primary: .hamstrings, secondary: [], equipment: .machine),
        LibraryExercise(name: "Standing Leg Curl", primary: .hamstrings, secondary: [], equipment: .machine),
        LibraryExercise(name: "Hip Abduction Machine", primary: .glutes, secondary: [], equipment: .machine),
        LibraryExercise(name: "Glute Kickback Machine", primary: .glutes, secondary: [], equipment: .machine),
        LibraryExercise(name: "Glute Drive Machine", primary: .glutes, secondary: [], equipment: .machine),
        LibraryExercise(name: "Seated Calf Raise Machine", primary: .calves, secondary: [], equipment: .machine),
        LibraryExercise(name: "Standing Calf Raise Machine", primary: .calves, secondary: [], equipment: .machine),
        LibraryExercise(name: "Ab Crunch Machine", primary: .core, secondary: [], equipment: .machine),
        LibraryExercise(name: "Smith Machine Squat", primary: .quads, secondary: [.glutes], equipment: .machine),
        LibraryExercise(name: "Smith Machine Bench Press", primary: .chest, secondary: [.triceps, .shoulders], equipment: .machine),
        LibraryExercise(name: "Seated Cable Row", primary: .back, secondary: [.biceps], equipment: .cable),
        LibraryExercise(name: "Single-Arm Cable Row", primary: .back, secondary: [.biceps], equipment: .cable),
        LibraryExercise(name: "Straight-Arm Pulldown", primary: .back, secondary: [], equipment: .cable),
        LibraryExercise(name: "Cable Chest Fly", primary: .chest, secondary: [], equipment: .cable),
        LibraryExercise(name: "Low-to-High Cable Fly", primary: .chest, secondary: [], equipment: .cable),
        LibraryExercise(name: "Cable Lateral Raise", primary: .shoulders, secondary: [], equipment: .cable),
        LibraryExercise(name: "Face Pull", primary: .shoulders, secondary: [.back], equipment: .cable),
        LibraryExercise(name: "Cable Curl", primary: .biceps, secondary: [], equipment: .cable),
        LibraryExercise(name: "Overhead Cable Triceps Extension", primary: .triceps, secondary: [], equipment: .cable),
        LibraryExercise(name: "Cable Glute Kickback", primary: .glutes, secondary: [], equipment: .cable),
        LibraryExercise(name: "Cable Pull-Through", primary: .glutes, secondary: [.hamstrings], equipment: .cable),
        LibraryExercise(name: "Cable Wood Chop", primary: .core, secondary: [], equipment: .cable),
        LibraryExercise(name: "Dumbbell Bench Press", primary: .chest, secondary: [.triceps, .shoulders], equipment: .dumbbell),
        LibraryExercise(name: "Incline Dumbbell Press", primary: .chest, secondary: [.triceps, .shoulders], equipment: .dumbbell),
        LibraryExercise(name: "Dumbbell Fly", primary: .chest, secondary: [], equipment: .dumbbell),
        LibraryExercise(name: "Dumbbell Shoulder Press", primary: .shoulders, secondary: [.triceps], equipment: .dumbbell),
        LibraryExercise(name: "Dumbbell Front Raise", primary: .shoulders, secondary: [], equipment: .dumbbell),
        LibraryExercise(name: "Dumbbell Reverse Fly", primary: .shoulders, secondary: [.back], equipment: .dumbbell),
        LibraryExercise(name: "Single-Arm Dumbbell Row", primary: .back, secondary: [.biceps], equipment: .dumbbell),
        LibraryExercise(name: "Hammer Curl", primary: .biceps, secondary: [], equipment: .dumbbell),
        LibraryExercise(name: "Incline Dumbbell Curl", primary: .biceps, secondary: [], equipment: .dumbbell),
        LibraryExercise(name: "Dumbbell Triceps Extension", primary: .triceps, secondary: [], equipment: .dumbbell),
        LibraryExercise(name: "Goblet Squat", primary: .quads, secondary: [.glutes, .core], equipment: .dumbbell),
        LibraryExercise(name: "Dumbbell Lunge", primary: .quads, secondary: [.glutes], equipment: .dumbbell),
        LibraryExercise(name: "Bulgarian Split Squat", primary: .quads, secondary: [.glutes], equipment: .dumbbell),
        LibraryExercise(name: "Dumbbell Romanian Deadlift", primary: .hamstrings, secondary: [.glutes], equipment: .dumbbell),
        LibraryExercise(name: "Dumbbell Step-up", primary: .quads, secondary: [.glutes], equipment: .dumbbell),
        LibraryExercise(name: "Incline Barbell Bench Press", primary: .chest, secondary: [.triceps, .shoulders], equipment: .barbell),
        LibraryExercise(name: "Close-Grip Bench Press", primary: .triceps, secondary: [.chest], equipment: .barbell),
        LibraryExercise(name: "Front Squat", primary: .quads, secondary: [.core, .glutes], equipment: .barbell),
        LibraryExercise(name: "Sumo Deadlift", primary: .glutes, secondary: [.hamstrings, .quads], equipment: .barbell),
        LibraryExercise(name: "Barbell Curl", primary: .biceps, secondary: [], equipment: .barbell),
        LibraryExercise(name: "Barbell Skull Crusher", primary: .triceps, secondary: [], equipment: .barbell),
        LibraryExercise(name: "Push-up", primary: .chest, secondary: [.triceps, .shoulders], equipment: .bodyweight),
        LibraryExercise(name: "Chin-up", primary: .back, secondary: [.biceps], equipment: .bodyweight),
        LibraryExercise(name: "Dip", primary: .triceps, secondary: [.chest, .shoulders], equipment: .bodyweight),
        LibraryExercise(name: "Inverted Row", primary: .back, secondary: [.biceps], equipment: .bodyweight),
        LibraryExercise(name: "Bodyweight Squat", primary: .quads, secondary: [.glutes], equipment: .bodyweight),
        LibraryExercise(name: "Reverse Lunge", primary: .quads, secondary: [.glutes], equipment: .bodyweight),
        LibraryExercise(name: "Glute Bridge", primary: .glutes, secondary: [.hamstrings], equipment: .bodyweight),
        LibraryExercise(name: "Crunch", primary: .core, secondary: [], equipment: .bodyweight),
        LibraryExercise(name: "Hanging Knee Raise", primary: .core, secondary: [], equipment: .bodyweight),
        LibraryExercise(name: "Lying Leg Raise", primary: .core, secondary: [], equipment: .bodyweight),
    ]

    static func equipment(for name: String) -> ExerciseEquipment? {
        definitions.first { key($0.name) == key(name) }?.equipment
    }

    private static func key(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// Add missing built-ins on upgrade. Existing IDs, names, sets and templates stay intact.
    @MainActor static func seedMissing(in context: ModelContext) throws {
        let existing = try context.fetch(FetchDescriptor<Exercise>())
        var names = Set(existing.map { key($0.name) })
        var inserted = false
        for definition in definitions where names.insert(key(definition.name)).inserted {
            context.insert(Exercise(name: definition.name, primary: definition.primary, secondary: definition.secondary))
            inserted = true
        }
        if inserted { try context.save() }
    }
}
