import SwiftUI
import SwiftData

struct WorkoutTemplateCard: View {
    let template: WorkoutTemplate
    let onStart: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(template.name).font(.title3.bold())
                    Text("\(template.exercises.count) exercises · \(template.plannedSetCount) sets")
                        .font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                }
                Spacer()
                Menu {
                    Button("Delete workout", role: .destructive, action: onDelete)
                } label: {
                    Image(systemName: "ellipsis").frame(width: 44, height: 44)
                }
                .accessibilityLabel("More options for \(template.name)")
            }
            Text(template.orderedExercises.map { $0.exercise.name }.joined(separator: " · "))
                .font(.subheadline).foregroundStyle(AppTheme.secondaryText).lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                Button("Start", action: onStart)
                    .buttonStyle(AccentButtonStyle())
                    .frame(minHeight: 44)
                Button("Edit", action: onEdit)
                    .buttonStyle(.bordered)
                    .frame(minHeight: 44)
                Spacer()
            }
        }.padding(.vertical, 8)
    }
}

#Preview {
    let container = SampleData.preview()
    let template = WorkoutTemplate(name: "Pull")
    container.mainContext.insert(template)
    let exercises = try! container.mainContext.fetch(FetchDescriptor<Exercise>())
    for (index, exercise) in exercises.filter({ $0.primary == .back || $0.primary == .biceps }).prefix(4).enumerated() {
        template.exercises.append(WorkoutTemplateExercise(exercise: exercise, orderIndex: index))
    }
    return AppList { WorkoutTemplateCard(template: template, onStart: {}, onEdit: {}, onDelete: {}) }
        .modelContainer(container)
}
