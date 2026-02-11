//
//  AppearanceSettingsView.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import SwiftUI

// MARK: - AppearanceSettingsView

struct AppearanceSettingsView: View {
    @Environment(\.theme) private var theme

    // MARK: - AppStorage Properties

    @AppStorage("panelTransparency") private var panelTransparency = 0.85
    @AppStorage("blurIntensity") private var blurIntensity = 20.0
    @AppStorage("showLanguageFlags") private var showLanguageFlags = true
    @AppStorage("compactMode") private var compactMode = false
    @AppStorage("accentColorHex") private var accentColorHex = "#268cf2"

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            transparencyCard
            blurIntensityCard
            languageFlagsCard
            compactModeCard
            accentColorCard
            restoreDefaultsSection
        }
    }

    // MARK: - Transparency Card

    private var transparencyCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Panel Transparency")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Spacer()
                    Text("\(Int(panelTransparency * 100))%")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundColor(theme.textSecondary)
                }
                Text("Adjust the transparency level of panels")
                    .font(.system(size: 12))
                    .foregroundColor(theme.textPlaceholder)
                Slider(value: $panelTransparency, in: 0.5...1.0, step: 0.05)
                    .tint(theme.primaryColor)
            }
        }
    }

    // MARK: - Blur Intensity Card

    private var blurIntensityCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Blur Intensity")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Spacer()
                    Text("\(Int(blurIntensity))")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundColor(theme.textSecondary)
                }
                Text("Adjust the background blur effect")
                    .font(.system(size: 12))
                    .foregroundColor(theme.textPlaceholder)
                Slider(value: $blurIntensity, in: 0...40, step: 1)
                    .tint(theme.primaryColor)
            }
        }
    }

    // MARK: - Language Flags Card

    private var languageFlagsCard: some View {
        SettingsCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Show Language Flags")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Text("Display country flags next to language names")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textPlaceholder)
                }
                Spacer()
                Toggle("", isOn: $showLanguageFlags)
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .tint(theme.primaryColor)
            }
        }
    }

    // MARK: - Compact Mode Card

    private var compactModeCard: some View {
        SettingsCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Compact Mode")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Text("Use a more compact layout with smaller spacing")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textPlaceholder)
                }
                Spacer()
                Toggle("", isOn: $compactMode)
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .tint(theme.primaryColor)
            }
        }
    }

    // MARK: - Accent Color Card

    private var accentColorCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Accent Color")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(theme.textPrimary)
                Text("Customize the primary accent color")
                    .font(.system(size: 12))
                    .foregroundColor(theme.textPlaceholder)

                HStack(spacing: 12) {
                    ForEach(presetColors) { preset in
                        Button(action: { accentColorHex = preset.hex }) {
                            Circle()
                                .fill(Color(hex: preset.hex) ?? .blue)
                                .frame(width: 28, height: 28)
                                .overlay(
                                    Circle()
                                        .stroke(
                                            accentColorHex == preset.hex
                                                ? theme.textPrimary
                                                : Color.clear,
                                            lineWidth: 2
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    Divider()
                        .frame(height: 28)

                    ColorPicker("", selection: accentColorBinding)
                        .labelsHidden()
                        .frame(width: 28, height: 28)
                }
            }
        }
    }

    // MARK: - Restore Defaults Section

    private var restoreDefaultsSection: some View {
        HStack {
            Spacer()
            Button(action: restoreDefaults) {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Restore Defaults")
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(theme.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(theme.buttonSecondaryBackground)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(theme.borderColor, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Accent Color Binding

    private var accentColorBinding: Binding<Color> {
        Binding(
            get: {
                Color(hex: accentColorHex)
                    ?? Color(red: 38/255, green: 140/255, blue: 242/255)
            },
            set: { accentColorHex = $0.hexString }
        )
    }

    // MARK: - Private Methods

    private func restoreDefaults() {
        panelTransparency = 0.85
        blurIntensity = 20.0
        showLanguageFlags = true
        compactMode = false
        accentColorHex = "#268cf2"
    }
}

// MARK: - Preset Colors

private struct PresetColor: Identifiable {
    let hex: String
    var id: String { hex }
}

private let presetColors: [PresetColor] = [
    PresetColor(hex: "#268cf2"),
    PresetColor(hex: "#a855f7"),
    PresetColor(hex: "#22c55e"),
    PresetColor(hex: "#f97316"),
    PresetColor(hex: "#ef4444")
]
