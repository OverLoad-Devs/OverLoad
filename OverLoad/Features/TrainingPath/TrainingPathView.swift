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
                    TrainingSetupView(model: model) {
                        withAnimation { model.createPath(context: context, sessions: sessions) }
                    }
                } else if let dashboard = model.dashboard {
                    TrainingDashboardView(dashboard: dashboard)
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(model.showsSetup ? .inline : .automatic)
            .toolbar {
                if model.showsSetup {
                    if model.hasProfile {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { withAnimation { model.cancelChangePlan() } }
                        }
                    }
                } else {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Change Plan", systemImage: "slider.horizontal.3") {
                            withAnimation { model.beginChangePlan() }
                        }
                    }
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

    private var title: String {
        guard model.showsSetup else { return "Training Path" }
        return model.hasProfile ? "Update Your Path" : "Set Up Your Path"
    }
}

#Preview("With a path") { TrainingPathView().modelContainer(TrainingPathPreviewData.container()) }
#Preview("New user") { TrainingPathView().modelContainer(SampleData.preview()) }
