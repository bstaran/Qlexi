//
//  ShortcutsSettingsView.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import Carbon
import SwiftUI

// MARK: - Shortcuts Settings View

struct ShortcutsSettingsView: View {
    @Environment(\.theme) private var theme
    @State private var recordingType: HotkeyType?
    @State private var resetID = UUID()

    var body: some View {
        Form {
            Section("Keyboard Shortcuts") {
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
            }

            Section {
                HStack {
                    Spacer()
                    Button(action: resetAllToDefaults) {
                        Label("Reset to Default", systemImage: "arrow.counterclockwise")
                    }
                    .buttonStyle(.bordered)
                    Spacer()
                }
                .listRowBackground(Color.clear)
            } footer: {
                Label(
                    "Select a shortcut, then press a new key combination.",
                    systemImage: "info.circle"
                )
                .font(AppTypography.metadata)
                .foregroundStyle(theme.textSecondary)
            }
        }
        .elqSettingsFormStyle()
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
    let hotkeyType: HotkeyType
    @Binding var isRecording: Bool

    var body: some View {
        SettingsControlRow(
            title: hotkeyType.displayName,
            description: hotkeyType.description
        ) {
            ShortcutRecorderView(
                hotkeyType: hotkeyType,
                isActive: $isRecording
            )
        }
        .padding(.vertical, 2)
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
        Button {
            toggleRecording()
        } label: {
            HStack(spacing: 4) {
                if isActive {
                    Text("Press shortcut…")
                        .font(AppTypography.control)
                        .foregroundStyle(theme.textSecondary)
                } else if displayText.isEmpty {
                    Text("Record Shortcut")
                        .font(AppTypography.control)
                        .foregroundStyle(theme.textSecondary)
                } else {
                    ForEach(parseKeyComponents(displayText), id: \.self) { key in
                        KeyTag(key: key)
                    }
                }
            }
            .frame(minWidth: 120, minHeight: 22)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel("\(hotkeyType.displayName) shortcut")
        .accessibilityValue(isActive ? "Recording" : displayText)
        .accessibilityHint(
            isActive
                ? "Press the new key combination"
                : "Starts recording a new key combination"
        )
        .onAppear { loadCurrentShortcut() }
        .onChange(of: isActive) { _, newValue in
            if newValue {
                startRecording()
            } else {
                stopRecording()
            }
        }
        .onDisappear {
            stopRecording()
            isActive = false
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
        removeLocalMonitor()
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
        removeLocalMonitor()
        HotkeyService.shared.registerHotkey(for: hotkeyType)
    }

    private func removeLocalMonitor() {
        guard let localMonitor else { return }

        NSEvent.removeMonitor(localMonitor)
        self.localMonitor = nil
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
    ShortcutsSettingsView()
        .frame(width: 620, height: 600)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    ShortcutsSettingsView()
        .frame(width: 620, height: 600)
        .withTheme()
        .preferredColorScheme(.light)
}
