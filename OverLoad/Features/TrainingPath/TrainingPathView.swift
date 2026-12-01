import SwiftUI
import SwiftData

struct TrainingPathView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutSession.date) private var sessions: [WorkoutSession]
    @State private var model = TrainingPathViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if model.showsSetup {
                    TrainingSetupView(model: model) { model.createPath(context: context, sessions: sessions) }
                } else if let dashboard = model.dashboard {
                    TrainingDashboardView(dashboard: dashboard)
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(model.showsSetup ? "Set Up Your Path" : "Training Path")
            .toolbar {
                if !model.showsSetup {
                    Button("Change Plan", systemImage: "slider.horizontal.3") { model.beginChangePlan() }
                }
            }
            .task { model.load(context: context, sessions: sessions) }
            .onChange(of: sessions.count) { model.load(context: context, sessions: sessions) }
            .alert("Training Path", isPresented: Binding(get: { model.errorMessage != nil },
                                                         set: { if !$0 { model.errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.errorMessage ?? "")
            }
        }
    }
}

#Preview("With a path") { TrainingPathView().modelContainer(TrainingPathPreviewData.container()) }
#Preview("New user") { TrainingPathView().modelContainer(SampleData.preview()) }
