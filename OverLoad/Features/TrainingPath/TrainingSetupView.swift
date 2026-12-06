import SwiftUI
import SwiftData

/// Three-step setup: goal, weekly availability, then equipment in a 3D gym. Shows progress,
/// slides between steps, and finishes by creating or updating the path.
struct TrainingSetupView: View {
    @Bindable var model: TrainingPathViewModel
    let onFinish: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var movingForward = true

    var body: some View {
        VStack(spacing: 0) {
            SetupProgressIndicator(current: model.step, isReachable: model.canGo(to:)) { target in
                move(forward: target.rawValue > model.step.rawValue) { model.go(to: target) }
            }
            .padding(.horizontal)
            .padding(.top, 4)
            .padding(.bottom, 8)

            ZStack {
                stepContent
                    .id(model.step)
                    .transition(transition)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
        }
        .safeAreaInset(edge: .bottom) { navigationBar }
        .appTheme()
    }

    @ViewBuilder private var stepContent: some View {
        switch model.step {
        case .goal: SetupGoalStepView(model: model)
        case .availability: SetupAvailabilityStepView(model: model)
        case .equipment: SetupEquipmentStepView(model: model)
        }
    }

    private var transition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(insertion: .move(edge: movingForward ? .trailing : .leading).combined(with: .opacity),
                           removal: .move(edge: movingForward ? .leading : .trailing).combined(with: .opacity))
    }

    private var navigationBar: some View {
        VStack(spacing: 10) {
            if model.isLastStep && model.hasProfile {
                Text("Updating restarts phase timing at Level 1. Unlocked exercise variations are kept.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.center)
            }
            HStack(spacing: 12) {
                if model.step != .goal {
                    Button {
                        move(forward: false) { model.back() }
                    } label: {
                        Label("Back", systemImage: "chevron.left")
                            .font(.body.weight(.semibold))
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                    }
                    .foregroundStyle(AppTheme.accentText)
                }
                Button {
                    if model.isLastStep {
                        onFinish()
                    } else {
                        move(forward: true) { model.next() }
                    }
                } label: {
                    Text(model.isLastStep ? "Finish Setup" : "Continue").frame(maxWidth: .infinity)
                }
                .buttonStyle(AccentButtonStyle())
                .disabled(!model.canContinue)
            }
        }
        .padding(.horizontal)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(AppTheme.background)
        .overlay(alignment: .top) { Divider() }
    }

    /// Sets the slide direction first, so the outgoing step leaves the way the new one arrives from.
    private func move(forward: Bool, _ change: @escaping () -> Void) {
        let animation: Animation = reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: 0.86)
        if movingForward == forward {
            withAnimation(animation, change)
        } else {
            movingForward = forward
            DispatchQueue.main.async { withAnimation(animation, change) }
        }
    }
}

/// Three segments that fill as the user advances; finished steps can be tapped to revisit them.
struct SetupProgressIndicator: View {
    let current: TrainingSetupStep
    let isReachable: (TrainingSetupStep) -> Bool
    let onSelect: (TrainingSetupStep) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                ForEach(TrainingSetupStep.allCases) { step in
                    Button { onSelect(step) } label: {
                        Capsule()
                            .fill(step.rawValue <= current.rawValue ? AppTheme.accentText : AppTheme.secondaryText.opacity(0.3))
                            .frame(height: 6)
                            .frame(maxWidth: .infinity, minHeight: 28)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(step == current || !isReachable(step))
                    .accessibilityLabel("Step \(step.number), \(step.title)")
                    .accessibilityValue(state(of: step))
                }
            }
            Text("Step \(current.number) of \(TrainingSetupStep.count) · \(current.title)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .accessibilityHidden(true)
        }
        .animation(.easeInOut(duration: 0.25), value: current)
    }

    private func state(of step: TrainingSetupStep) -> String {
        if step == current { return "current step" }
        return step.rawValue < current.rawValue ? "completed" : "not started"
    }
}

/// Large heading and one-line explanation at the top of each step.
struct SetupStepHeader: View {
    let step: TrainingSetupStep

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(step.heading).font(.title2.bold())
            Text(step.subtitle).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

#Preview("New user") {
    NavigationStack {
        TrainingSetupView(model: TrainingPathViewModel()) {}
            .navigationTitle("Set Up Your Path")
            .navigationBarTitleDisplayMode(.inline)
    }
    .modelContainer(SampleData.preview())
}

#Preview("Progress indicator") {
    SetupProgressIndicator(current: .availability, isReachable: { _ in true }) { _ in }
        .padding()
        .appTheme()
        .modelContainer(SampleData.preview())
}
