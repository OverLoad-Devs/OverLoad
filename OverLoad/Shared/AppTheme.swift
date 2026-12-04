import SwiftUI
import UIKit

/// Named assets resolve automatically against the current light/dark appearance.
enum AppTheme {
    static let background = Color("AppBackground")
    static let surface = Color("AppSurface")
    static let text = Color("AppText")
    static let secondaryText = Color("AppSecondaryText")
    static let accentFill = Color("AppAccentFill")
    static let onAccent = Color("AppOnAccent")
    static let accentText = Color("AccentColor")
    static let warning = Color("AppWarning")

    @MainActor static func configureNavigationAppearance() {
        let background = UIColor(named: "AppBackground") ?? .systemBackground
        let secondary = UIColor(named: "AppSecondaryText") ?? .secondaryLabel
        let accent = UIColor(named: "AccentColor") ?? .tintColor
        let tabs = UITabBarAppearance()
        tabs.configureWithOpaqueBackground()
        tabs.backgroundColor = background
        for layout in [tabs.stackedLayoutAppearance, tabs.inlineLayoutAppearance, tabs.compactInlineLayoutAppearance] {
            layout.normal.iconColor = secondary
            layout.normal.titleTextAttributes = [.foregroundColor: secondary]
            layout.selected.iconColor = accent
            layout.selected.titleTextAttributes = [.foregroundColor: accent]
        }
        UITabBar.appearance().standardAppearance = tabs
        UITabBar.appearance().scrollEdgeAppearance = tabs
        UITabBar.appearance().tintColor = accent
    }
}

extension View {
    func appTheme() -> some View {
        foregroundStyle(AppTheme.text)
            .tint(AppTheme.accentText)
            .background(AppTheme.background)
    }
}

/// Lime stays the same in both appearances; its label is always dark.
struct AccentButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(AppTheme.onAccent)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 44)
            .background(AppTheme.accentFill, in: RoundedRectangle(cornerRadius: 12))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}
