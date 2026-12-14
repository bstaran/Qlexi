import SwiftUI

// MARK: - Menu Picker Metrics

internal enum MenuPickerMetrics {
    internal static let height: CGFloat = AppLayout.controlMedium
    internal static let cornerRadius: CGFloat = AppRadius.small
    internal static let leadingPadding: CGFloat = AppSpacing.medium
    internal static let trailingPadding: CGFloat = AppSpacing.small
    internal static let defaultMinWidth: CGFloat = AppLayout.hudWidth / 2
    internal static let chevronSize: CGFloat = AppLayout.iconSmall
    internal static let focusLineWidth: CGFloat = AppStroke.focus
}

// MARK: - Menu Picker

internal struct MenuPicker<SelectionValue: Hashable, Content: View>: View {
    private let title: String
    @Binding private var selection: SelectionValue
    private let selectedLabel: String
    private let minWidth: CGFloat
    private let maxWidth: CGFloat?
    private let accessibilityHintText: String?
    private let content: Content

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false
    @FocusState private var isFocused: Bool

    internal init(
        title: String,
        selection: Binding<SelectionValue>,
        selectedLabel: String,
        minWidth: CGFloat = MenuPickerMetrics.defaultMinWidth,
        maxWidth: CGFloat? = nil,
        accessibilityHint: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        _selection = selection
        self.selectedLabel = selectedLabel
        self.minWidth = minWidth
        self.maxWidth = maxWidth
        self.accessibilityHintText = accessibilityHint
        self.content = content()
    }

    internal var body: some View {
        let shape = AppRadius.shape(MenuPickerMetrics.cornerRadius)
        let backgroundColor = Self.resolveBackground(
            isHovered: isHovered,
            isEnabled: isEnabled,
            theme: theme
        )

        Menu {
            Picker(title, selection: $selection) {
                content
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: AppSpacing.small) {
                Text(selectedLabel)
                    .font(typography.body)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 0)

                Image(systemName: "chevron.down")
                    .font(.system(size: MenuPickerMetrics.chevronSize, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.leading, MenuPickerMetrics.leadingPadding)
            .padding(.trailing, MenuPickerMetrics.trailingPadding)
            .frame(minWidth: minWidth, maxWidth: maxWidth, minHeight: MenuPickerMetrics.height, alignment: .leading)
            .fixedSize(horizontal: true, vertical: false)
            .background(backgroundColor, in: shape)
            .overlay {
                if isFocused {
                    shape.stroke(theme.brandPrimary, lineWidth: MenuPickerMetrics.focusLineWidth)
                }
            }
            .contentShape(shape)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .focused($isFocused)
        .opacity(isEnabled ? 1 : AppOpacity.disabled)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .onHover { isHovered = $0 }
        .accessibilityLabel(title)
        .accessibilityValue(selectedLabel)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(
            accessibilityHintText
                ?? language.text(
                    ko: "선택하려면 메뉴를 엽니다",
                    en: "Opens a menu to choose an option"
                )
        )
    }

    internal static func resolveBackground(
        isHovered: Bool,
        isEnabled: Bool = true,
        theme: AnyThemeColors
    ) -> Color {
        guard isEnabled else { return theme.hoverOverlay }
        return isHovered ? theme.buttonSecondaryHover : theme.hoverOverlay
    }
}

// MARK: - Preview

#Preview("Light") {
    MenuPicker(
        title: "앱 언어",
        selection: .constant("ko"),
        selectedLabel: "한국어"
    ) {
        Text("시스템 설정 따르기").tag("system")
        Text("한국어").tag("ko")
        Text("English").tag("en")
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    MenuPicker(
        title: "앱 언어",
        selection: .constant("ko"),
        selectedLabel: "한국어"
    ) {
        Text("시스템 설정 따르기").tag("system")
        Text("한국어").tag("ko")
        Text("English").tag("en")
    }
    .padding(AppSpacing.large)
    .withTheme()
    .preferredColorScheme(.dark)
}
