//
//  GlassIconButton.swift
//  ELQ
//

import SwiftUI

struct GlassIconButton: View {
    @Environment(\.theme) private var theme
    let icon: String
    var action: () -> Void = {}

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(isHovered ? theme.textPrimary : theme.textTertiary)
                .frame(width: 28, height: 28)
                .background(theme.buttonSecondaryBackground.opacity(0.3))
                .overlay(
                    RoundedRectangle(cornerRadius: GlassRadius.small)
                        .stroke(theme.borderColor, lineWidth: 1)
                )
                .cornerRadius(GlassRadius.small)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

struct HeaderIconButton: View {
    @Environment(\.theme) private var theme
    let icon: String
    var action: () -> Void = {}

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(isHovered ? theme.textPrimary : theme.textTertiary)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

struct FooterTextButton: View {
    @Environment(\.theme) private var theme
    let icon: String
    let label: String
    var action: () -> Void = {}

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                Text(label)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundColor(isHovered ? theme.textSecondary : theme.textTertiary)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

#Preview("Dark") {
    HStack(spacing: 12) {
        GlassIconButton(icon: "doc.on.doc")
        GlassIconButton(icon: "speaker.wave.2")
        HeaderIconButton(icon: "clock.arrow.circlepath")
        FooterTextButton(icon: "clock.arrow.circlepath", label: "History")
    }
    .padding()
    .background(Color(red: 16/255, green: 25/255, blue: 34/255))
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    HStack(spacing: 12) {
        GlassIconButton(icon: "doc.on.doc")
        GlassIconButton(icon: "speaker.wave.2")
        HeaderIconButton(icon: "clock.arrow.circlepath")
        FooterTextButton(icon: "clock.arrow.circlepath", label: "History")
    }
    .padding()
    .background(Color(red: 248/255, green: 250/255, blue: 252/255))
    .withTheme()
    .preferredColorScheme(.light)
}
