import SwiftUI
import SwiftData

/// Step 3: tap equipment in a 3D gym (or the matching buttons below it), or choose bodyweight only.
/// A live preview shows which exercises the choices give.
struct SetupEquipmentStepView: View {
    @Bindable var model: TrainingPathViewModel
    @State private var resetToken = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SetupStepHeader(step: .equipment)
                gym
                bodyweightOption
                equipmentButtons
                planPreview
            }
            .padding()
        }
        .sensoryFeedback(.selection, trigger: model.equipment)
        .sensoryFeedback(.selection, trigger: model.isBodyweightOnly)
    }

    private var gym: some View {
        GymSceneView(selection: model.equipment, resetToken: resetToken) { item in
            model.toggleEquipment(item)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("3D gym")
        .accessibilityValue(model.equipmentSummary)
        .accessibilityHint("Use the equipment buttons below to choose items.")
        .frame(height: 340)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(alignment: .topLeading) {
            Label("Drag to turn · Tap to select", systemImage: "hand.tap")
                .font(.caption.weight(.medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(10)
                .accessibilityHidden(true)
        }
        .overlay(alignment: .topTrailing) {
            Button {
                resetToken += 1
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .foregroundStyle(AppTheme.text)
            .padding(6)
            .accessibilityLabel("Reset view")
        }
        .overlay(alignment: .bottom) {
            if let feedback = model.equipmentFeedback {
                Text(feedback)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(12)
                    .id(feedback)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                    .accessibilityHidden(true)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.equipmentFeedback)
    }

    private var bodyweightOption: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { model.toggleBodyweightOnly() }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "figure.strengthtraining.functional")
                    .font(.title3)
                    .foregroundStyle(model.isBodyweightOnly ? AppTheme.onAccent : AppTheme.accentText)
                    .frame(width: 44, height: 44)
                    .background(model.isBodyweightOnly ? AppTheme.accentFill : AppTheme.accentText.opacity(0.14),
                                in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("No equipment — bodyweight only").font(.headline).foregroundStyle(AppTheme.text)
                    Text("Push-ups, squats, bridges and more").font(.footnote).foregroundStyle(AppTheme.secondaryText)
                }
                Spacer(minLength: 0)
                Image(systemName: model.isBodyweightOnly ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(model.isBodyweightOnly ? AppTheme.accentText : AppTheme.secondaryText)
            }
            .padding(14)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(model.isBodyweightOnly ? AppTheme.accentText : AppTheme.secondaryText.opacity(0.15),
                                  lineWidth: model.isBodyweightOnly ? 2 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(model.isBodyweightOnly ? .isSelected : [])
    }

    private var equipmentButtons: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Your equipment").font(.headline)
                Spacer()
                Text(model.equipmentSummary).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                ForEach(TrainingEquipment.gymItems) { item in
                    let selected = model.isSelected(item)
                    Button {
                        model.toggleEquipment(item)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: selected ? "checkmark" : "plus").font(.caption.weight(.bold))
                            Text(item.title).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .foregroundStyle(selected ? AppTheme.onAccent : AppTheme.text)
                        .background(selected ? AppTheme.accentFill : AppTheme.surface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item.title)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            if !model.selectedCardio.isEmpty {
                Label("Cardio equipment is saved to your profile. Training Path plans strength work for now.",
                      systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .animation(.easeInOut(duration: 0.15), value: model.equipment)
    }

    private var planPreview: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Your plan will include", systemImage: "list.bullet.rectangle").font(.headline)
            if model.isComplete(.equipment) {
                Text(model.planPreview.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
            } else {
                Text("Tap equipment in the gym, or choose bodyweight only.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16))
        .animation(.easeInOut(duration: 0.2), value: model.planPreview)
    }
}

#Preview("Equipment step") {
    let model = TrainingPathViewModel()
    for item in [TrainingEquipment.dumbbells, .bench, .squatRack, .barbell] { model.toggleEquipment(item) }
    for weekday in [2, 4, 6] { model.toggleDay(weekday) }
    return SetupEquipmentStepView(model: model)
        .appTheme()
        .modelContainer(SampleData.preview())
}
