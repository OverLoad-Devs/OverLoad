import SwiftUI
import SwiftData

struct SetRow: View {
    @AppStorage("weightUnit") private var unit = WeightUnit.pounds
    let number: Int
    var showsColumnLabels = true
    var defaults = SetDefaults(reps: 8, weight: 0)
    @Binding var set: DraftSet
    @FocusState private var focusedField: Field?
    private enum Field: Hashable { case reps, weight }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 12) {
                Text("\(number)")
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(set.isCompleted ? AppTheme.accentText : AppTheme.secondaryText)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 4) {
                    if showsColumnLabels { Text("Reps").font(.caption).foregroundStyle(AppTheme.secondaryText) }
                    TextField(String(defaults.reps), text: $set.repsText)
                        .multilineTextAlignment(.center).frame(minHeight: 44)
                        .keyboardType(.numberPad).focused($focusedField, equals: .reps)
                        .submitLabel(.next).onSubmit { focusedField = .weight }
                        .accessibilityLabel("Set \(number) reps")
                }
                VStack(alignment: .leading, spacing: 4) {
                    if showsColumnLabels { Text("Weight (\(unit.symbol))").font(.caption).foregroundStyle(AppTheme.secondaryText) }
                    TextField(unit.number(defaults.weight), text: $set.weightText)
                        .multilineTextAlignment(.center).frame(minHeight: 44)
                        .keyboardType(.decimalPad).focused($focusedField, equals: .weight)
                        .accessibilityLabel("Set \(number) weight in \(unit.title)")
                }
                Button {
                    set.complete(using: defaults)
                    if set.isCompleted { focusedField = nil }
                } label: {
                    Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(set.isCompleted ? AppTheme.accentText : AppTheme.secondaryText)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.borderless)
                .disabled(!set.isCompleted && !set.canComplete(using: defaults))
                .accessibilityLabel(set.isCompleted ? "Undo set \(number) completion" : "Mark set \(number) complete")
                .accessibilityValue(set.isCompleted ? "Completed" : "Not completed")
            }.textFieldStyle(.roundedBorder)
            if let previous = set.previous {
                HStack {
                    Text("Previous: \(unit.coachText(previous))").font(.caption).foregroundStyle(AppTheme.secondaryText)
                    Spacer()
                    if set.canUsePrevious {
                        Button("Use previous") { set.usePrevious() }
                            .font(.caption).buttonStyle(.borderless).frame(minHeight: 44)
                            .accessibilityLabel("Use previous reps and weight for set \(number)")
                    }
                }
            }
            if !set.isCompleted && !set.canComplete(using: defaults),
               let message = set.validationMessage {
                Label(message, systemImage: "exclamationmark.circle")
                    .font(.caption).foregroundStyle(.red)
            }
        }.padding(.vertical, 2)
        .onChange(of: unit, initial: true) { _, newUnit in set.changeUnit(to: newUnit) }
    }
}

#Preview {
    @Previewable @State var set = DraftSet(reps: 10, weight: 95)
    SetRow(number: 1, set: $set).padding().modelContainer(SampleData.preview())
}

struct SetColumnHeader: View {
    @AppStorage("weightUnit") private var unit = WeightUnit.pounds
    var body: some View {
        HStack(spacing: 12) {
            Text("Set").frame(width: 24)
            Text("Reps").frame(maxWidth: .infinity)
            Text("Weight (\(unit.symbol))").frame(maxWidth: .infinity)
            Text("Done").frame(width: 44)
        }
        .font(.caption).foregroundStyle(AppTheme.secondaryText)
        .accessibilityHidden(true)
    }
}

#Preview("Set columns") {
    SetColumnHeader().padding().modelContainer(SampleData.preview())
}
