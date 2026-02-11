//
//  SettingsComponents.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import SwiftUI

// MARK: - Sidebar Menu Item

struct SidebarMenuItem: View {
    @Environment(\.theme) private var theme
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .frame(width: 20)

                Text(title)
                    .font(.system(size: 13, weight: .medium))

                Spacer()
            }
            .foregroundColor(isSelected ? theme.primaryColor : theme.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                isSelected
                    ? theme.primaryColor.opacity(0.15)
                    : (isHovered ? theme.buttonSecondaryHover.opacity(0.5) : Color.clear)
            )
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 8)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - Settings Card

struct SettingsCard<Content: View>: View {
    @Environment(\.theme) private var theme
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.buttonSecondaryBackground.opacity(0.3))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(theme.borderColor, lineWidth: 1)
        )
    }
}

// MARK: - Key Tag

struct KeyTag: View {
    @Environment(\.theme) private var theme
    let key: String

    var body: some View {
        Text(key)
            .font(.system(size: 11, weight: .medium, design: .monospaced))
            .foregroundColor(theme.textPrimary.opacity(0.9))
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(theme.buttonSecondaryBackground)
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(theme.borderColor, lineWidth: 1)
            )
    }
}
