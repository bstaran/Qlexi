//
//  SettingsComponents.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import SwiftUI

// MARK: - Settings Row Label

struct SettingsRowLabel: View {
    let title: String
    let description: String
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(AppTypography.control.weight(.medium))

            Text(description)
                .font(AppTypography.supporting)
                .foregroundStyle(theme.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Settings Control Row

/// Title/description on the left, control vertically centered on the right.
struct SettingsControlRow<Control: View>: View {
    let title: String
    let description: String
    @ViewBuilder private let control: () -> Control

    init(
        title: String,
        description: String,
        @ViewBuilder control: @escaping () -> Control
    ) {
        self.title = title
        self.description = description
        self.control = control
    }

    var body: some View {
        HStack(alignment: .center, spacing: AppSpacing.large) {
            SettingsRowLabel(title: title, description: description)

            Spacer(minLength: AppSpacing.medium)

            control()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityHint(description)
        .listRowBackground(Color.clear)
    }
}

// MARK: - Settings Form Style

extension View {
    /// Grouped Form layout without inset section-card chrome.
    func elqSettingsFormStyle() -> some View {
        modifier(ELQSettingsFormStyleModifier())
    }
}

private struct ELQSettingsFormStyleModifier: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .background(theme.stageBackground)
    }
}

// MARK: - Key Tag

struct KeyTag: View {
    let key: String

    var body: some View {
        Text(key)
            .font(AppTypography.metadata.monospaced().weight(.medium))
            .foregroundStyle(.primary)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(
                Color(nsColor: .controlBackgroundColor),
                in: RoundedRectangle(cornerRadius: 4)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
            }
    }
}
