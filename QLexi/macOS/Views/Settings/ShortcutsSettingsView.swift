//
//  ShortcutsSettingsView.swift
//  QLexi
//
//  Created by BongChun An on 2/11/26.
//

import Carbon
import SwiftUI

// MARK: - Shortcuts Settings View

internal struct ShortcutsSettingsView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @State private var recordingType: HotkeyType?
    @State private var resetID = UUID()

    internal var body: some View {
        Form {
            Section(language.text(ko: "키보드 단축키", en: "Keyboard Shortcuts")) {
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
                SettingsControlRow(
                    title: language.text(ko: "단축키 초기화", en: "Reset Shortcuts"),
                    description: language.text(
                        ko: "모든 키보드 단축키를 기본 설정으로 되돌립니다",
                        en: "Restore all keyboard shortcuts to their default key bindings"
                    )
                ) {
                    Button(action: resetAllToDefaults) {
                        Label(
                            language.text(ko: "기본값 복원", en: "Reset to Default"),
                            systemImage: "arrow.counterclockwise"
                        )
                            .labelStyle(.titleAndIcon)
                    }
                    .appButtonStyle(.secondary)
                    .fixedSize()
                }
            } footer: {
                Label {
                    Text(
                        SettingsTextWrapping.format(
                            language.text(
                                ko: "단축키를 선택한 뒤 새 키 조합을 누르세요. Esc를 누르면 취소됩니다.",
                                en: "Select a shortcut, then press a new key combination. Press Esc to cancel."
                            )
                        )
                    )
                    .multilineTextAlignment(.leading)
                    .lineSpacing(2)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "info.circle")
                }
                .labelStyle(.titleAndIcon)
                .font(typography.supporting)
                .foregroundStyle(theme.textSecondary)
                .padding(.top, AppSpacing.xSmall)
            }
        }
        .qlexiSettingsFormStyle()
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
    @Environment(\.appLanguage) private var language
    let hotkeyType: HotkeyType
    @Binding var isRecording: Bool

    var body: some View {
        SettingsControlRow(
            title: hotkeyType.displayName(in: language),
            description: hotkeyType.description(in: language)
        ) {
            ShortcutRecorderView(
                hotkeyType: hotkeyType,
                isActive: $isRecording
            )
        }
    }
}

// MARK: - Shortcut Recorder View

private struct ShortcutRecorderView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    let hotkeyType: HotkeyType
    @Binding var isActive: Bool
    @State private var displayText: String = ""
    @State private var localMonitor: Any?
    @State private var isHovered = false
    @State private var isClearHovered = false

    private var isCustomized: Bool {
        displayText.isEmpty == false && displayText != hotkeyType.defaultHotkey.displayString
    }

    var body: some View {
        HStack(spacing: AppSpacing.small) {
            Button {
                toggleRecording()
            } label: {
                HStack(spacing: AppSpacing.xSmall) {
                    if isActive {
                        Text(language.text(ko: "단축키 입력…", en: "Press shortcut…"))
                            .font(typography.font(for: .metadata, weight: .medium))
                            .foregroundStyle(theme.textPrimary)
                    } else if displayText.isEmpty {
                        Text(language.text(ko: "단축키 기록", en: "Record Shortcut"))
                            .font(typography.font(for: .metadata, weight: .medium))
                            .foregroundStyle(theme.textSecondary)
                    } else {
                        ForEach(
                            Array(ShortcutKeyParser.components(from: displayText).enumerated()),
                            id: \.offset
                        ) { _, key in
                            Text(key)
                                .font(typography.control.monospacedDigit())
                                .foregroundStyle(theme.textPrimary)
                        }
                    }
                }
                .padding(.horizontal, AppSpacing.medium)
                .frame(minHeight: AppLayout.controlMedium)
                .background(pillBackground, in: Capsule())
                .overlay {
                    Capsule()
                        .stroke(pillBorderColor, lineWidth: isActive ? AppStroke.focus : AppStroke.hairline)
                }
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .onHover { isHovered = $0 }
            .animation(AppMotion.feedbackAnimation, value: isActive)
            .animation(AppMotion.feedbackAnimation, value: isHovered)
            .help(
                isActive
                    ? language.text(
                        ko: "새 키 조합을 누르거나 Esc로 취소하세요",
                        en: "Press a new key combination or Esc to cancel"
                    )
                    : language.text(ko: "클릭하여 단축키 변경", en: "Click to change shortcut")
            )
            .accessibilityLabel(
                language.text(
                    ko: "\(hotkeyType.displayName(in: language)) 단축키",
                    en: "\(hotkeyType.displayName(in: language)) shortcut"
                )
            )
            .accessibilityValue(isActive ? language.text(ko: "입력 중", en: "Recording") : displayText)
            .accessibilityHint(
                isActive
                    ? language.text(ko: "새 키 조합을 입력하세요", en: "Press the new key combination")
                    : language.text(ko: "새 키 조합 입력을 시작합니다", en: "Starts recording a new key combination")
            )

            Button(action: handleClearAction) {
                Image(systemName: "xmark")
                    .font(.system(size: AppLayout.iconSmall, weight: .semibold))
                    .foregroundStyle(clearButtonForeground)
                    .frame(width: AppLayout.controlMedium, height: AppLayout.controlMedium)
                    .background(clearButtonBackground, in: Circle())
                    .overlay {
                        Circle()
                            .stroke(clearButtonBorderColor, lineWidth: AppStroke.hairline)
                    }
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .onHover { isClearHovered = $0 }
            .animation(AppMotion.feedbackAnimation, value: isActive)
            .animation(AppMotion.feedbackAnimation, value: isClearHovered)
            .help(clearButtonHelp)
            .accessibilityLabel(clearButtonAccessibilityLabel)
        }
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

    // MARK: - Styling

    private var pillBackground: Color {
        if isActive {
            return theme.brandPrimaryMuted
        }
        if isHovered {
            return theme.hoverOverlay
        }
        return theme.inputBackground
    }

    private var pillBorderColor: Color {
        if isActive {
            return theme.brandPrimary
        }
        if isHovered {
            return theme.borderColorHover
        }
        return theme.subtleBorder
    }

    private var clearButtonForeground: Color {
        if isActive {
            return theme.brandPrimary
        }
        return isClearHovered ? theme.textPrimary : theme.textSecondary
    }

    private var clearButtonBackground: Color {
        if isActive {
            return theme.brandPrimaryMuted
        }
        if isClearHovered {
            return theme.hoverOverlay
        }
        return theme.inputBackground
    }

    private var clearButtonBorderColor: Color {
        if isActive {
            return theme.brandPrimary
        }
        if isClearHovered {
            return theme.borderColorHover
        }
        return theme.subtleBorder
    }

    private var clearButtonHelp: String {
        if isActive {
            return language.text(ko: "단축키 입력 취소", en: "Cancel recording shortcut")
        }
        if isCustomized {
            return language.text(
                ko: "기본 단축키(\(hotkeyType.defaultHotkey.displayString))로 되돌리기",
                en: "Reset to default (\(hotkeyType.defaultHotkey.displayString))"
            )
        }
        return language.text(ko: "단축키 다시 설정", en: "Change shortcut")
    }

    private var clearButtonAccessibilityLabel: String {
        let name = hotkeyType.displayName(in: language)
        if isActive {
            return language.text(ko: "\(name) 단축키 입력 취소", en: "Cancel recording \(name) shortcut")
        }
        if isCustomized {
            return language.text(ko: "\(name) 단축키 초기화", en: "Reset \(name) shortcut")
        }
        return language.text(ko: "\(name) 단축키 변경", en: "Change \(name) shortcut")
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

    private func handleClearAction() {
        if isActive {
            isActive = false
        } else if isCustomized {
            resetSingleShortcut()
        } else {
            isActive = true
        }
    }

    private func resetSingleShortcut() {
        HotkeyService.shared.resetToDefault(for: hotkeyType)
        displayText = hotkeyType.defaultHotkey.displayString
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

            if keyCode == UInt32(kVK_Escape), modifiers == 0 {
                isActive = false
                return nil
            }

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
        .frame(width: 720, height: 600)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    ShortcutsSettingsView()
        .frame(width: 720, height: 600)
        .withTheme()
        .preferredColorScheme(.light)
}
