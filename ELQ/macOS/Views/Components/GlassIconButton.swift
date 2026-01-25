//
//  GlassIconButton.swift
//  ELQ
//

import SwiftUI

struct GlassIconButton: View {
    let icon: String
    var action: () -> Void = {}

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(isHovered ? GlassTheme.textPrimary : GlassTheme.textTertiary)
                .frame(width: 28, height: 28)
                .background(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: GlassRadius.small)
                        .stroke(GlassTheme.borderColor, lineWidth: 1)
                )
                .cornerRadius(GlassRadius.small)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

struct HeaderIconButton: View {
    let icon: String
    var action: () -> Void = {}

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(isHovered ? GlassTheme.textPrimary : GlassTheme.textTertiary)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

struct FooterTextButton: View {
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
            .foregroundColor(isHovered ? GlassTheme.textSecondary : GlassTheme.textTertiary)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

#Preview {
    HStack(spacing: 12) {
        GlassIconButton(icon: "doc.on.doc")
        GlassIconButton(icon: "speaker.wave.2")
        HeaderIconButton(icon: "clock.arrow.circlepath")
        FooterTextButton(icon: "clock.arrow.circlepath", label: "History")
    }
    .padding()
    .background(GlassTheme.windowBackground)
}
