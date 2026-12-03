import SwiftUI
import SwiftData

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var colorScheme: ColorScheme? {
        switch self { case .system: nil; case .light: .light; case .dark: .dark }
    }
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("appAppearance") private var appearance = AppAppearance.dark
    @AppStorage("weightUnit") private var unit = WeightUnit.pounds

    var body: some View {
        NavigationStack {
            AppForm {
                Section("Appearance") {
                    Picker("Theme", selection: $appearance) {
                        ForEach(AppAppearance.allCases) { Text($0.title).tag($0) }
                    }
                }
                Section {
                    Picker("Weight unit", selection: $unit) {
                        ForEach(WeightUnit.allCases) { Text($0.title).tag($0) }
                    }
                } header: { Text("Workout preferences") } footer: {
                    Text("Applies to logging, history and coaching. Switching units converts weights; your saved workouts stay the same. Zero weight means bodyweight. Coach targets may show decimals after conversion.")
                }
                Section("About") {
                    LabeledContent("App", value: "OverLoad")
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                    Text("Built for CSC 211. Load Coach suggestions are advisory and never change your logged sets.")
                        .font(.footnote).foregroundStyle(AppTheme.secondaryText)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }.preferredColorScheme(appearance.colorScheme)
    }
}

struct SettingsButton: View {
    @State private var showsSettings = false
    var body: some View {
        Button("Settings", systemImage: "gearshape") { showsSettings = true }
            .labelStyle(.iconOnly)
            .sheet(isPresented: $showsSettings) { SettingsView() }
    }
}

#Preview { SettingsView().modelContainer(SampleData.preview()) }
#Preview("Settings button") { SettingsButton().modelContainer(SampleData.preview()) }
