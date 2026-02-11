//
//  ShortcutsSettingsView.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import SwiftUI
import Carbon

// MARK: - Shortcuts Settings View

struct ShortcutsSettingsView: View {
    @Environment(\.theme) private var theme

    @State private var recordingType: HotkeyType?
    @State private var resetID = UUID()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(HotkeyType.allCases, id: \.self) { hotkeyType in
                StitchShortcutRow(
                    hotkeyType: hotkeyType,
                    isRecording: Binding(
                        get: { recordingType == hotkeyType },
                        set: { newValue in
                            recordingType = newValue ? hotkeyType : nil
                        }
                    )
                )
                .id("\(hotkeyType.rawValue)-\(resetID)")
            }

            resetButton

            infoText
        }
    }

    // MARK: - Reset Button

    private var resetButton: some View {
        HStack {
            Spacer()
            Button(action: resetAllToDefaults) {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Reset to Default")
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

    // MARK: - Info Text

    private var infoText: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle")
                .font(.system(size: 14))
            Text("Click a shortcut field to record a new key combination.")
                .font(.system(size: 11))
        }
        .foregroundColor(theme.textPlaceholder)
        .padding(.top, 16)
    }

    // MARK: - Private Methods

    private func resetAllToDefaults() {
        recordingType = nil
        for type in HotkeyType.allCases {
            HotkeyService.shared.resetToDefault(for: type)
        }
        resetID = UUID()
    }
}

// MARK: - Stitch Shortcut Row

private struct StitchShortcutRow: View {
    @Environment(\.theme) private var theme

    let hotkeyType: HotkeyType
    @Binding var isRecording: Bool

    var body: some View {
        SettingsCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(hotkeyType.displayName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Text(hotkeyType.description)
                        .font(.system(size: 12))
                        .foregroundColor(theme.textPlaceholder)
                }

                Spacer()

                ShortcutRecorderView(
                    hotkeyType: hotkeyType,
                    isActive: $isRecording
                )
            }
        }
    }
}

// MARK: - Shortcut Recorder View

private struct ShortcutRecorderView: View {
    @Environment(\.theme) private var theme

    let hotkeyType: HotkeyType
    @Binding var isActive: Bool
    @State private var displayText: String = ""
    @State private var localMonitor: Any?

    var body: some View {
        HStack(spacing: 4) {
            if displayText.isEmpty {
                Text("Click to record")
                    .font(.system(size: 11))
                    .foregroundColor(theme.textPlaceholder)
            } else {
                ForEach(parseKeyComponents(displayText), id: \.self) { key in
                    KeyTag(key: key)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minWidth: 120)
        .background(theme.inputBackground)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isActive ? theme.primaryColor : theme.borderColor, lineWidth: 1)
        )
        .shadow(color: isActive ? theme.primaryColor.opacity(0.3) : .clear, radius: 4)
        .onAppear { loadCurrentShortcut() }
        .onTapGesture { toggleRecording() }
        .onChange(of: isActive) { _, newValue in
            if newValue {
                startRecording()
            } else {
                stopRecording()
            }
        }
    }

    // MARK: - Private Methods

    private func loadCurrentShortcut() {
        let key = hotkeyType.userDefaultsKey
        if let data = UserDefaults.standard.data(forKey: key),
           let hotkey = try? JSONDecoder().decode(HotkeyData.self, from: data) {
            displayText = hotkey.displayString
        } else {
            displayText = hotkeyType.defaultHotkey.displayString
        }
    }

    private func toggleRecording() {
        isActive.toggle()
    }

    private func startRecording() {
        HotkeyService.shared.unregisterHotkey(for: hotkeyType)

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let modifiers = event.modifierFlags.carbonFlags
            let keyCode = UInt32(event.keyCode)

            let newHotkey = HotkeyData(keyCode: keyCode, modifiers: modifiers)
            guard newHotkey.isValid else { return event }

            HotkeyService.shared.updateHotkey(newHotkey, for: hotkeyType)
            displayText = newHotkey.displayString
            isActive = false
            return nil
        }
    }

    private func stopRecording() {
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
        HotkeyService.shared.registerHotkey(for: hotkeyType)
    }

    /// displayString(예: "⌘⇧E", "⌥H", "⌃⌥F12")을 개별 키 컴포넌트로 분리
    private func parseKeyComponents(_ text: String) -> [String] {
        let modifierSymbols: Set<Character> = [
            "\u{2303}",  // ⌃ Control
            "\u{2325}",  // ⌥ Option
            "\u{21E7}",  // ⇧ Shift
            "\u{2318}"   // ⌘ Command
        ]

        var components: [String] = []
        var keyPart = ""

        for char in text {
            if modifierSymbols.contains(char) {
                components.append(String(char))
            } else {
                keyPart.append(char)
            }
        }

        if !keyPart.isEmpty {
            components.append(keyPart)
        }

        return components
    }
}

// MARK: - NSEvent.ModifierFlags Carbon Extension

private extension NSEvent.ModifierFlags {
    var carbonFlags: UInt32 {
        var flags: UInt32 = 0
        if contains(.command) { flags |= UInt32(cmdKey) }
        if contains(.option) { flags |= UInt32(optionKey) }
        if contains(.control) { flags |= UInt32(controlKey) }
        if contains(.shift) { flags |= UInt32(shiftKey) }
        return flags
    }
}

// MARK: - Preview

#Preview("Dark") {
    ScrollView {
        ShortcutsSettingsView()
            .padding(24)
    }
    .frame(width: 500, height: 600)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    ScrollView {
        ShortcutsSettingsView()
            .padding(24)
    }
    .frame(width: 500, height: 600)
    .withTheme()
    .preferredColorScheme(.light)
}
