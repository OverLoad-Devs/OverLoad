import SwiftUI
import SwiftData

struct WorkoutView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutTemplate.name) private var templates: [WorkoutTemplate]
    @Query private var sessions: [WorkoutSession]
    @State private var model = WorkoutViewModel()
    @State private var showPicker = false
    @State private var confirmCancel = false
    @State private var confirmFinish = false
    @State private var exerciseToRemove: DraftExercise?
    @State private var confirmRemove = false
    @State private var showCreateTemplate = false
    @State private var editingTemplate: WorkoutTemplate?
    @State private var templateToDelete: WorkoutTemplate?
    @State private var confirmDeleteTemplate = false

    init(model: WorkoutViewModel = WorkoutViewModel()) {
        _model = State(initialValue: model)
    }

    var body: some View {
        NavigationStack {
            Group {
                if model.isActive {
                    List {
                        Section {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Elapsed").font(.caption).foregroundStyle(.secondary)
                                        TimelineView(.periodic(from: .now, by: 1)) { timeline in
                                            Text(WorkoutDuration.formatted(model.elapsed(at: timeline.date)))
                                                .font(.title2.bold().monospacedDigit())
                                                .accessibilityLabel("Elapsed workout time")
                                                .accessibilityValue(WorkoutDuration.formatted(model.elapsed(at: timeline.date)))
                                        }
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 4) {
                                        Text("Completed volume").font(.caption).foregroundStyle(.secondary)
                                        Text("\(model.completedVolume.formatted()) lb·reps")
                                            .font(.subheadline.monospacedDigit())
                                    }
                                }
                                ProgressView(value: Double(model.completedSetCount), total: Double(max(1, model.setCount)))
                                    .accessibilityLabel("Workout set progress")
                                    .accessibilityValue("\(model.completedSetCount) of \(model.setCount) sets completed")
                                Text("\(model.completedSetCount) of \(model.setCount) sets complete")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }.padding(.vertical, 4)
                        } footer: {
                            Text("Enter reps and pounds, then check off each set. Swipe a set to remove it.")
                        }
                        ForEach($model.exercises) { $entry in
                            Section {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(entry.exercise.name).font(.headline)
                                        Spacer()
                                        Menu {
                                            Button("Remove exercise", role: .destructive) {
                                                if entry.sets.isEmpty { model.removeExercise(id: entry.id) }
                                                else { exerciseToRemove = entry; confirmRemove = true }
                                            }
                                        } label: { Image(systemName: "ellipsis").frame(width: 44, height: 44) }
                                        .accessibilityLabel("Options for \(entry.exercise.name)")
                                    }
                                    Text("\(entry.completedSetCount) of \(entry.sets.count) sets complete")
                                        .font(.caption).foregroundStyle(.secondary)
                                    CoachSuggestionView(suggestion: suggestion(entry.exercise))
                                }.listRowSeparator(.hidden)
                                SetColumnHeader().listRowSeparator(.hidden)
                                ForEach($entry.sets) { $set in
                                    SetRow(number: (entry.sets.firstIndex { $0.id == set.id } ?? 0) + 1,
                                           showsColumnLabels: false, set: $set)
                                }.onDelete { entry.sets.remove(atOffsets: $0) }
                                Button("Add set", systemImage: "plus") {
                                    model.addSet(to: entry.id, suggestion: suggestion(entry.exercise))
                                }
                            }
                        }
                        Button("Pick exercise", systemImage: "plus.circle") { showPicker = true }
                        if let error = model.errorMessage {
                            Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(.red)
                        }

                    }
                } else {
                    List {
                        if let summary = model.lastSavedSummary {
                            Section {
                                Label("\(summary.name) saved", systemImage: "checkmark.circle.fill")
                                    .font(.headline).foregroundStyle(.green)
                                Text("\(summary.setCount) sets · \(WorkoutDuration.formatted(summary.duration)) · \(summary.volume.formatted()) lb·reps")
                                Text("View your weights and sets in History.").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Section {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Build your routine").font(.headline)
                                Text("Save your exercises and sets once, then start logging whenever you train.")
                                    .font(.subheadline).foregroundStyle(.secondary)
                                HStack(spacing: 12) {
                                    Button("Create Workout") { showCreateTemplate = true }
                                        .buttonStyle(.borderedProminent).frame(minHeight: 44)
                                    Button("Start Empty Workout") { model.start() }
                                        .buttonStyle(.borderless).frame(minHeight: 44)
                                }
                            }.padding(.vertical, 4)
                        }
                        Section("Your workouts") {
                            if templates.isEmpty {
                                Text("Create a workout like Pull, add your exercises and planned sets, then start it here.")
                                    .foregroundStyle(.secondary)
                            }
                            ForEach(templates) { template in
                                WorkoutTemplateCard(template: template, onStart: {
                                    model.start(template: template, sessions: sessions)
                                }, onEdit: {
                                    editingTemplate = template
                                }, onDelete: {
                                    templateToDelete = template; confirmDeleteTemplate = true
                                })
                            }
                        }
                        if let error = model.errorMessage {
                            Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(.red)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if model.isActive {
                    VStack(spacing: 8) {
                        Text(model.completedSetCount == 0
                             ? "Check off a valid set to save your workout."
                             : "Only checked sets will be saved.")
                            .font(.caption).foregroundStyle(.secondary)
                        Button {
                            if model.hasPendingSets { confirmFinish = true }
                            else { model.finish(context: context) }
                        } label: {
                            Text("Finish Workout")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!model.canSave)
                    }.padding().background(.regularMaterial)
                }
            }
            .navigationTitle(model.isActive ? model.workoutName : "Workouts")
            .navigationBarTitleDisplayMode(model.isActive ? .inline : .large)
            .toolbar {
                if model.isActive {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Cancel", role: .destructive) { confirmCancel = true }
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
                }
            }
            .confirmationDialog("Finish with \(model.completedSetCount) of \(model.setCount) sets?",
                                isPresented: $confirmFinish, titleVisibility: .visible) {
                Button("Save completed sets") { model.finish(context: context) }
            } message: {
                Text("Unchecked sets will not be saved or included in Load Coach history. Your workout template stays unchanged.")
            }
            .confirmationDialog("Discard this workout?", isPresented: $confirmCancel, titleVisibility: .visible) {
                Button("Discard workout", role: .destructive) { model.cancel() }
            }
            .confirmationDialog("Remove \(exerciseToRemove?.exercise.name ?? "exercise") and its sets?",
                                isPresented: $confirmRemove,
                                titleVisibility: .visible) {
                Button("Remove from workout", role: .destructive) {
                    if let entry = exerciseToRemove { model.removeExercise(id: entry.id) }
                    exerciseToRemove = nil
                }
            } message: {
                Text("This only removes it from this draft. Your saved history stays unchanged.")
            }
            .confirmationDialog("Delete \(templateToDelete?.name ?? "workout") template?",
                                isPresented: $confirmDeleteTemplate, titleVisibility: .visible) {
                Button("Delete template", role: .destructive) {
                    if let template = templateToDelete {
                        model.deleteTemplate(template, context: context)
                    }
                    templateToDelete = nil
                }
            } message: { Text("Your completed workouts and exercise library stay unchanged.") }
            .sheet(isPresented: $showCreateTemplate) { TemplateEditorView() }
            .sheet(item: $editingTemplate) { TemplateEditorView(template: $0) }
            .sheet(isPresented: $showPicker) {
                ExercisePickerView(selectedIDs: Set(model.exercises.map(\.id))) { model.add($0) }
            }
        }
    }

    private func suggestion(_ exercise: Exercise) -> Suggestion {
        LoadCoachViewModel.suggestion(for: exercise, sessions: sessions)
    }
}

#Preview { WorkoutView().modelContainer(SampleData.preview()) }

#Preview("Active workout") {
    let container = SampleData.preview()
    let model = WorkoutViewModel()
    let exercises = try! container.mainContext.fetch(FetchDescriptor<Exercise>())
    let sessions = try! container.mainContext.fetch(FetchDescriptor<WorkoutSession>())
    let template = WorkoutTemplate(name: "Pull")
    container.mainContext.insert(template)
    for (index, name) in ["Lat Pulldown", "Barbell Row"].enumerated() {
        if let exercise = exercises.first(where: { $0.name == name }) {
            template.exercises.append(WorkoutTemplateExercise(exercise: exercise, orderIndex: index))
        }
    }
    model.start(template: template, sessions: sessions, at: .now.addingTimeInterval(-300))
    if !model.exercises.isEmpty {
        model.exercises[0].sets[0].reps = 10
        model.exercises[0].sets[0].weight = 95
        model.exercises[0].sets[0].toggleCompletion()
    }
    return WorkoutView(model: model).modelContainer(container)
}
