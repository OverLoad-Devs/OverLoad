import SwiftUI
import SwiftData

struct SessionDetailView: View {
    @AppStorage("weightUnit") private var unit = WeightUnit.pounds
    let session: WorkoutSession
    var body: some View {
        AppList {
            Text(session.date, format: .dateTime.month().day().year().hour().minute())
            StatCard(title: "Duration", value: session.duration.map(WorkoutDuration.formatted) ?? "Not recorded")
            StatCard(title: "Total volume", value: "\(unit.volume(HistoryViewModel.volume(session)))")
            ForEach(HistoryViewModel.groups(session)) { group in
                Section(group.exercise.name) {
                    ForEach(group.sets) { set in
                        Text("\(set.reps) reps × \(unit.weight(set.weight))")
                    }
                }
            }
        }.navigationTitle(session.name)
    }
}

#Preview {
    let container = SampleData.preview()
    let session = try! container.mainContext.fetch(FetchDescriptor<WorkoutSession>())[0]
    NavigationStack { SessionDetailView(session: session) }.modelContainer(container)
}
