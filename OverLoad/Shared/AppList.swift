import SwiftUI
import SwiftData

/// Row backgrounds belong inside the list builder; setting them on List itself has no effect.
struct AppList<Content: View>: View {
    private let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        List {
            content.listRowBackground(AppTheme.surface)
        }
        .scrollContentBackground(.hidden)
        .appTheme()
    }
}

struct AppForm<Content: View>: View {
    private let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        Form {
            content.listRowBackground(AppTheme.surface)
        }
        .scrollContentBackground(.hidden)
        .appTheme()
    }
}

#Preview("Themed list") {
    AppList {
        Section("Next workout") {
            Text("Pull")
            Button("Start") {}.buttonStyle(AccentButtonStyle())
            Text("12 planned sets").foregroundStyle(AppTheme.secondaryText)
        }
    }.modelContainer(SampleData.preview())
}

#Preview("Themed form") {
    @Previewable @State var name = "Pull"
    AppForm { TextField("Workout name", text: $name) }.modelContainer(SampleData.preview())
}
