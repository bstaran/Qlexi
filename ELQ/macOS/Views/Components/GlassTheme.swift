import SwiftUI

// MARK: - Glass Theme Colors
struct GlassTheme {
    // Primary Color (#2b8cee)
    static let primaryColor = Color(red: 43/255, green: 140/255, blue: 238/255)

    // Background Colors (Dark Theme)
    static let windowBackground = Color(red: 16/255, green: 25/255, blue: 34/255)
    static let windowBackgroundTranslucent = Color(red: 16/255, green: 25/255, blue: 34/255).opacity(0.6)
    static let cardBackground = Color(red: 24/255, green: 35/255, blue: 46/255).opacity(0.5)
    static let inputBackground = Color.black.opacity(0.3)
    static let footerBackground = Color.black.opacity(0.2)

    // Border Colors
    static let borderColor = Color.white.opacity(0.1)
    static let borderColorHover = Color.white.opacity(0.2)
    static let dividerColor = Color.white.opacity(0.05)

    // Text Colors
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.7)
    static let textTertiary = Color.white.opacity(0.5)
    static let textPlaceholder = Color.white.opacity(0.3)

    // Glow Effects
    static let glowBlue = Color(red: 43/255, green: 140/255, blue: 238/255).opacity(0.2)
    static let glowPurple = Color(red: 139/255, green: 92/255, blue: 246/255).opacity(0.15)

    // Button Colors
    static let buttonSecondaryBackground = Color.white.opacity(0.1)
    static let buttonSecondaryHover = Color.white.opacity(0.15)
}

// MARK: - Glass View Modifiers
extension View {
    /// 글래스 카드 스타일 적용
    func glassCard(cornerRadius: CGFloat = 12) -> some View {
        self
            .background(GlassTheme.cardBackground)
            .cornerRadius(cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(GlassTheme.borderColor, lineWidth: 1)
            )
    }

    /// 글래스 입력 필드 스타일 적용
    func glassInput(cornerRadius: CGFloat = 8) -> some View {
        self
            .background(GlassTheme.inputBackground)
            .cornerRadius(cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(GlassTheme.borderColor, lineWidth: 1)
            )
    }

    /// 글래스 버튼 스타일 적용
    func glassButton(cornerRadius: CGFloat = 8) -> some View {
        self
            .background(GlassTheme.buttonSecondaryBackground)
            .cornerRadius(cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(GlassTheme.borderColor, lineWidth: 1)
            )
    }
}

// MARK: - Glass Button Style
struct GlassPrimaryButtonStyle: ButtonStyle {
    var isDisabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.white)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isDisabled ? GlassTheme.primaryColor.opacity(0.5) : GlassTheme.primaryColor)
            )
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .shadow(color: GlassTheme.primaryColor.opacity(0.3), radius: configuration.isPressed ? 4 : 8, x: 0, y: 4)
    }
}

struct GlassSecondaryButtonStyle: ButtonStyle {
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(GlassTheme.textPrimary)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(configuration.isPressed ? GlassTheme.buttonSecondaryHover : GlassTheme.buttonSecondaryBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(GlassTheme.borderColor, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.9 : 1.0)
    }
}

// MARK: - Footer Icon Button
struct FooterIconButton: View {
    let icon: String
    let label: String
    var action: () -> Void = {}

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                Text(label)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundColor(GlassTheme.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isHovered ? GlassTheme.buttonSecondaryHover : GlassTheme.buttonSecondaryBackground)
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(GlassTheme.borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}
