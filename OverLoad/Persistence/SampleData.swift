import Foundation
import SwiftData

@MainActor enum SampleData {
    static func exercises() -> [Exercise] {
        ExerciseLibrary.definitions.map { Exercise(name: $0.name, primary: $0.primary, secondary: $0.secondary) }
    }

    static func preview() -> ModelContainer {
        do {
            let container = try AppPersistence.makeContainer(inMemory: true)
            let context = container.mainContext
            let exercises = try context.fetch(FetchDescriptor<Exercise>())
            if let exercise = exercises.first {
                let session = WorkoutSession(date: .now.addingTimeInterval(-86400))
                context.insert(session)
                for index in 0..<3 {
                    let set = WorkoutSet(exercise: exercise, reps: 10, weight: 95, orderIndex: index)
                    session.sets.append(set)
                }
                try context.save()
            }
            return container
        } catch { fatalError("Preview data could not be created: \(error)") }
    }
}
