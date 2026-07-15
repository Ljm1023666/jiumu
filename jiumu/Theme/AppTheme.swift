import SwiftUI

enum AppTheme {
    /// Stitch primary `#0058BC`
    static let primary = Color(red: 0 / 255, green: 88 / 255, blue: 188 / 255)
    /// iOS system-like grouped background
    static let groupedBackground = Color(uiColor: .systemGroupedBackground)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    static let onSurface = Color.primary
    static let secondaryLabel = Color.secondary
    static let outlineVariant = Color(red: 193 / 255, green: 198 / 255, blue: 215 / 255).opacity(0.5)
    static let urgent = Color(red: 158 / 255, green: 61 / 255, blue: 0 / 255)
    static let countdownBackground = Color(red: 1, green: 244 / 255, blue: 229 / 255)
    static let countdownForeground = Color(red: 230 / 255, green: 81 / 255, blue: 0 / 255)
    static let openStatus = Color(red: 22 / 255, green: 163 / 255, blue: 74 / 255)
    static let error = Color(red: 186 / 255, green: 26 / 255, blue: 26 / 255)
    static let secondary = Color(red: 0 / 255, green: 106 / 255, blue: 104 / 255)
    static let human = Color(red: 176 / 255, green: 88 / 255, blue: 0 / 255)
    static let background = Color(uiColor: .systemGroupedBackground)
    static let surfaceLow = Color(uiColor: .tertiarySystemGroupedBackground)

    static let horizontalPadding: CGFloat = 16
    static let cardRadius: CGFloat = 12
    static let buttonRadius: CGFloat = 12
}

extension View {
    func jiumuCard() -> some View {
        self
            .background(AppTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous))
    }
}
