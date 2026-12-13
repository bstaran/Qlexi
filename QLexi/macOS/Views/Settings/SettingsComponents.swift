//
//  SettingsComponents.swift
//  QLexi
//
//  Created by BongChun An on 2/11/26.
//

import SwiftUI

// MARK: - Settings Layout Metrics

internal enum SettingsLayout {
    internal static let maxContentWidth: CGFloat = 720
    internal static let inputFieldWidth: CGFloat = 260
    internal static let inputFieldHeight: CGFloat = 32
    internal static let inputCornerRadius: CGFloat = 7
    internal static let rowVerticalPadding: CGFloat = 4
    internal static let rowBackgroundOpacity: Double = 0.45
}

// MARK: - Settings Text Wrapping

internal enum SettingsTextWrapping {
    nonisolated private static let wordJoiner = "\u{2060}"
    nonisolated private static let maxProtectedWordLength = 16

    /// Prevents Korean words from breaking mid-word in SwiftUI `Text` while keeping
    /// spaces, slashes, and long tokens (such as URLs) free to wrap naturally.
    nonisolated internal static func format(_ text: String) -> String {
        guard text.unicodeScalars.contains(where: isHangulScalar) else {
            return text
        }

        var result = ""
        result.reserveCapacity(text.count * 2)

        var token = ""
        for character in text {
            if character.isWhitespace || character == "/" {
                if token.isEmpty == false {
                    result.append(formatToken(token))
                    token.removeAll(keepingCapacity: true)
                }
                result.append(character)
            } else {
                token.append(character)
            }
        }

        if token.isEmpty == false {
            result.append(formatToken(token))
        }

        return result
    }

    nonisolated private static func formatToken(_ token: String) -> String {
        guard token.count > 1,
              token.count <= maxProtectedWordLength,
              token.unicodeScalars.contains(where: isHangulScalar) else {
            return token
        }

        return token.map(String.init).joined(separator: wordJoiner)
    }

    nonisolated private static func isHangulScalar(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0xAC00...0xD7A3, // Hangul Syllables
             0x1100...0x11FF, // Hangul Jamo
             0x3130...0x318F: // Hangul Compatibility Jamo
            return true
        default:
            return false
        }
    }
}

// MARK: - Shortcut Key Parser

internal enum ShortcutKeyParser {
    nonisolated private static let modifierSymbols: Set<Character> = [
        "\u{2303}", // Control
        "\u{2325}", // Option
        "\u{21E7}", // Shift
        "\u{2318}"  // Command
    ]

    /// Splits display strings (such as "⌘⇧E" or "⌃⌥F12") into individual keycap tokens.
    nonisolated internal static func components(from text: String) -> [String] {
        var result: [String] = []
        var keyPart = ""

        for character in text {
            if modifierSymbols.contains(character) {
                result.append(String(character))
            } else {
                keyPart.append(character)
            }
        }

        if keyPart.isEmpty == false {
            result.append(keyPart)
        }

        return result
    }
}

// MARK: - Settings Row Label

internal struct SettingsRowLabel: View {
    internal let title: String
    internal let description: String
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    internal var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
            Text(SettingsTextWrapping.format(title))
                .font(typography.font(for: .control, weight: .medium))
                .foregroundStyle(theme.textPrimary)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)

            if description.isEmpty == false {
                Text(SettingsTextWrapping.format(description))
                    .font(typography.supporting)
                    .foregroundStyle(theme.textSecondary)
                    .lineSpacing(2)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Settings Control Row

/// Title/description on the left, control vertically centered on the right.
internal struct SettingsControlRow<Control: View>: View {
    internal let title: String
    internal let description: String
    @Environment(\.theme) private var theme
    @ViewBuilder private let control: () -> Control

    internal init(
        title: String,
        description: String,
        @ViewBuilder control: @escaping () -> Control
    ) {
        self.title = title
        self.description = description
        self.control = control
    }

    internal var body: some View {
        HStack(alignment: .center, spacing: AppSpacing.large) {
            SettingsRowLabel(title: title, description: description)

            control()
                .fixedSize()
                .layoutPriority(1)
        }
        .padding(.vertical, SettingsLayout.rowVerticalPadding)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityHint(description)
        .listRowBackground(theme.windowBackground.opacity(SettingsLayout.rowBackgroundOpacity))
    }
}

// MARK: - Settings Form Style

internal extension View {
    /// Grouped Form layout centered to a comfortable reading column on the shared stage canvas.
    func qlexiSettingsFormStyle() -> some View {
        modifier(QLexiSettingsFormStyleModifier())
    }

    /// Uniform left-aligned input bezel that bypasses macOS grouped Form label/alignment overrides.
    func qlexiSettingsInputField(width: CGFloat = SettingsLayout.inputFieldWidth) -> some View {
        modifier(QLexiSettingsInputFieldModifier(width: width))
    }

    /// Applies the subtle grouped row fill shared across non-control rows inside settings forms.
    func qlexiSettingsRowSurface() -> some View {
        modifier(QLexiSettingsRowSurfaceModifier())
    }
}

private struct QLexiSettingsFormStyleModifier: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        GeometryReader { proxy in
            let horizontalMargin = max(
                AppSpacing.xLarge,
                (proxy.size.width - SettingsLayout.maxContentWidth) / 2
            )

            content
                .formStyle(.grouped)
                .scrollContentBackground(.hidden)
                .contentMargins(.horizontal, horizontalMargin, for: .scrollContent)
                .contentMargins(.top, AppSpacing.small, for: .scrollContent)
                .contentMargins(.bottom, AppSpacing.xLarge, for: .scrollContent)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .liquidGlassPane(fallbackFill: theme.stageBackground)
    }
}

private struct QLexiSettingsRowSurfaceModifier: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .listRowBackground(theme.windowBackground.opacity(SettingsLayout.rowBackgroundOpacity))
    }
}

private struct QLexiSettingsInputFieldModifier: ViewModifier {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @FocusState private var isFocused: Bool
    let width: CGFloat

    func body(content: Content) -> some View {
        content
            .labelsHidden()
            .textFieldStyle(.plain)
            .multilineTextAlignment(.leading)
            .foregroundStyle(theme.textPrimary)
            .focused($isFocused)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .frame(width: width, height: SettingsLayout.inputFieldHeight, alignment: .leading)
            .background(
                theme.inputBackground,
                in: RoundedRectangle(cornerRadius: SettingsLayout.inputCornerRadius, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: SettingsLayout.inputCornerRadius, style: .continuous)
                    .stroke(
                        isFocused ? theme.brandPrimary : theme.subtleBorder,
                        lineWidth: isFocused ? 1.5 : 1
                    )
            }
            .contentShape(
                RoundedRectangle(cornerRadius: SettingsLayout.inputCornerRadius, style: .continuous)
            )
            .onTapGesture {
                isFocused = true
            }
            .animation(AppMotion.feedbackAnimation, value: isFocused)
    }
}

// MARK: - Settings Text Field

internal struct SettingsTextField: View {
    internal let placeholder: String
    @Binding internal var text: String
    internal let isMonospaced: Bool
    internal let width: CGFloat

    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language

    internal init(
        _ placeholder: String,
        text: Binding<String>,
        isMonospaced: Bool = false,
        width: CGFloat = SettingsLayout.inputFieldWidth
    ) {
        self.placeholder = placeholder
        _text = text
        self.isMonospaced = isMonospaced
        self.width = width
    }

    internal var body: some View {
        TextField("", text: $text, prompt: Text(placeholder))
            .font(isMonospaced ? typography.body.monospaced() : typography.body)
            .qlexiSettingsInputField(width: width)
    }
}

// MARK: - Settings Secret Field

internal struct SettingsSecretField: View {
    internal let placeholder: String
    @Binding internal var text: String
    @Binding internal var isRevealed: Bool
    internal let width: CGFloat
    internal let visibilityHint: String?

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @FocusState private var isFocused: Bool
    @State private var isToggleHovered = false

    internal init(
        placeholder: String,
        text: Binding<String>,
        isRevealed: Binding<Bool>,
        width: CGFloat = SettingsLayout.inputFieldWidth,
        visibilityHint: String? = nil
    ) {
        self.placeholder = placeholder
        _text = text
        _isRevealed = isRevealed
        self.width = width
        self.visibilityHint = visibilityHint
    }

    internal var body: some View {
        HStack(spacing: 6) {
            Group {
                if isRevealed {
                    TextField("", text: $text, prompt: Text(placeholder))
                } else {
                    SecureField("", text: $text, prompt: Text(placeholder))
                }
            }
            .labelsHidden()
            .textFieldStyle(.plain)
            .multilineTextAlignment(.leading)
            .font(typography.body.monospaced())
            .foregroundStyle(theme.textPrimary)
            .focused($isFocused)
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                isRevealed.toggle()
            } label: {
                Image(systemName: isRevealed ? "eye.slash" : "eye")
                    .font(typography.supporting)
                    .frame(width: 22, height: 22)
                    .background(
                        isToggleHovered ? theme.hoverOverlay : .clear,
                        in: RoundedRectangle(cornerRadius: 5, style: .continuous)
                    )
            }
            .buttonStyle(.plain)
            .foregroundStyle(isToggleHovered ? theme.textPrimary : theme.textSecondary)
            .onHover { isToggleHovered = $0 }
            .accessibilityLabel(
                isRevealed
                    ? language.text(ko: "API 키 숨기기", en: "Hide API key")
                    : language.text(ko: "API 키 보기", en: "Show API key")
            )
            .accessibilityHint(
                visibilityHint
                    ?? language.text(
                        ko: "API 키 표시 여부를 전환합니다",
                        en: "Toggles whether the API key is visible"
                    )
            )
            .help(
                isRevealed
                    ? language.text(ko: "API 키 숨기기", en: "Hide API key")
                    : language.text(ko: "API 키 보기", en: "Show API key")
            )
        }
        .padding(.leading, 10)
        .padding(.trailing, 5)
        .frame(width: width, height: SettingsLayout.inputFieldHeight, alignment: .leading)
        .background(
            theme.inputBackground,
            in: RoundedRectangle(cornerRadius: SettingsLayout.inputCornerRadius, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: SettingsLayout.inputCornerRadius, style: .continuous)
                .stroke(
                    isFocused ? theme.brandPrimary : theme.subtleBorder,
                    lineWidth: isFocused ? 1.5 : 1
                )
        }
        .contentShape(
            RoundedRectangle(cornerRadius: SettingsLayout.inputCornerRadius, style: .continuous)
        )
        .onTapGesture {
            isFocused = true
        }
        .animation(AppMotion.feedbackAnimation, value: isFocused)
    }
}

// MARK: - Settings Callout Banner

internal struct SettingsCalloutBanner: View {
    internal let message: String
    internal let systemImage: String
    internal let tint: Color
    internal let dismissAccessibilityLabel: String?
    internal let onDismiss: (() -> Void)?

    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language

    internal init(
        message: String,
        systemImage: String = "exclamationmark.triangle.fill",
        tint: Color,
        dismissAccessibilityLabel: String? = nil,
        onDismiss: (() -> Void)? = nil
    ) {
        self.message = message
        self.systemImage = systemImage
        self.tint = tint
        self.dismissAccessibilityLabel = dismissAccessibilityLabel
        self.onDismiss = onDismiss
    }

    internal var body: some View {
        HStack(alignment: .top, spacing: AppSpacing.small) {
            Label {
                Text(SettingsTextWrapping.format(message))
                    .multilineTextAlignment(.leading)
                    .lineSpacing(2)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: systemImage)
            }
            .labelStyle(.titleAndIcon)
            .frame(maxWidth: .infinity, alignment: .leading)

            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(dismissAccessibilityLabel ?? language.text(ko: "닫기", en: "Dismiss"))
                .help(language.text(ko: "닫기", en: "Dismiss"))
            }
        }
        .font(typography.supporting)
        .foregroundStyle(tint)
        .padding(.horizontal, AppSpacing.medium)
        .padding(.vertical, AppSpacing.small + 2)
        .liquidGlassPanel(
            cornerRadius: GlassRadius.small,
            tintColor: tint.opacity(0.10),
            fallbackFill: tint.opacity(0.10),
            showsShadow: false
        )
        .overlay {
            RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                .stroke(tint.opacity(0.24), lineWidth: 1)
        }
    }
}

// MARK: - Key Tag

internal struct KeyTag: View {
    internal let key: String
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography

    internal var body: some View {
        Text(key)
            .font(typography.font(for: .metadata, weight: .semibold).monospaced())
            .foregroundStyle(theme.textPrimary)
            .frame(minWidth: 22, minHeight: 22)
            .padding(.horizontal, 6)
            .background(
                theme.inputBackground,
                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(theme.subtleBorder, lineWidth: 1)
            }
            .shadow(color: theme.shadowColor.opacity(0.25), radius: 0.5, x: 0, y: 1)
    }
}
