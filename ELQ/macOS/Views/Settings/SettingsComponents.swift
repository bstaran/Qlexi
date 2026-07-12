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

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(AppTypography.control)

            Text(description)
                .font(AppTypography.supporting)
                .foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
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
