import Carbon
import SwiftUI

/// 단축키 입력을 캡처하는 뷰
struct HotkeyRecorderView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    let hotkeyType: HotkeyType
    @ObservedObject var hotkeyService = HotkeyService.shared
    @State private var isRecording = false
    @State private var pendingHotkey: HotkeyData?
    @State private var showInvalidAlert = false

    init(for type: HotkeyType) {
        self.hotkeyType = type
    }

    var body: some View {
        HStack {
            Text(hotkeyType.displayName)
            Spacer()

            // 단축키 표시/입력 버튼
            Button(action: { isRecording.toggle() }) {
                Text(displayText)
                    .frame(minWidth: 80)
                    .padding(.horizontal, AppSpacing.medium)
                    .padding(.vertical, AppSpacing.small)
            }
            .buttonStyle(HotkeyButtonStyle(isRecording: isRecording, theme: theme))
            .focusable()
            .onKeyPress { keyPress in
                guard isRecording else { return .ignored }
                return handleKeyPress(keyPress)
            }

            // 기본값으로 리셋 버튼
            Button(action: resetToDefault) {
                Image(systemName: "arrow.counterclockwise")
                    .font(typography.metadata)
            }
            .buttonStyle(.borderless)
            .help("기본 단축키(\(hotkeyType.defaultHotkey.displayString))로 되돌리기")
            .disabled(currentHotkey == hotkeyType.defaultHotkey)
        }
        .alert("유효하지 않은 단축키", isPresented: $showInvalidAlert) {
            Button("확인", role: .cancel) { }
        } message: {
            Text("단축키에는 최소 하나의 보조 키(⌘, ⌥, ⌃, ⇧)가 포함되어야 합니다.")
        }
    }

    private var currentHotkey: HotkeyData {
        hotkeyService.hotkey(for: hotkeyType)
    }

    private var displayText: String {
        if isRecording {
            if let pending = pendingHotkey {
                return pending.displayString
            }
            return "입력 대기..."
        }
        return hotkeyService.displayString(for: hotkeyType)
    }

    private func handleKeyPress(_ keyPress: KeyPress) -> KeyPress.Result {
        // ESC 키로 취소
        if keyPress.key == .escape {
            isRecording = false
            pendingHotkey = nil
            return .handled
        }

        // Modifier만 눌렀을 때는 대기
        let modifiers = carbonModifiers(from: keyPress.modifiers)
        let keyCode = carbonKeyCode(from: keyPress.key)

        // 유효한 키 조합인지 확인
        guard keyCode != 0 else { return .handled }

        let newHotkey = HotkeyData(keyCode: keyCode, modifiers: modifiers)
        pendingHotkey = newHotkey

        if newHotkey.isValid {
            // 유효한 단축키면 저장
            hotkeyService.updateHotkey(newHotkey, for: hotkeyType)
            isRecording = false
            pendingHotkey = nil
        } else {
            // 유효하지 않으면 알림
            showInvalidAlert = true
            pendingHotkey = nil
        }

        return .handled
    }

    private func resetToDefault() {
        hotkeyService.resetToDefault(for: hotkeyType)
    }

    // MARK: - Key Code Conversion

    private func carbonModifiers(from modifiers: SwiftUI.EventModifiers) -> UInt32 {
        var result: UInt32 = 0

        if modifiers.contains(.command) {
            result |= UInt32(cmdKey)
        }
        if modifiers.contains(.option) {
            result |= UInt32(optionKey)
        }
        if modifiers.contains(.control) {
            result |= UInt32(controlKey)
        }
        if modifiers.contains(.shift) {
            result |= UInt32(shiftKey)
        }

        return result
    }

    private func carbonKeyCode(from key: KeyEquivalent) -> UInt32 {
        // KeyEquivalent에서 Carbon keyCode로 변환
        let char = key.character
        return keyCodeMap[char] ?? 0
    }

    private let keyCodeMap: [Character: UInt32] = [
        // 알파벳
        "a": UInt32(kVK_ANSI_A), "A": UInt32(kVK_ANSI_A),
        "b": UInt32(kVK_ANSI_B), "B": UInt32(kVK_ANSI_B),
        "c": UInt32(kVK_ANSI_C), "C": UInt32(kVK_ANSI_C),
        "d": UInt32(kVK_ANSI_D), "D": UInt32(kVK_ANSI_D),
        "e": UInt32(kVK_ANSI_E), "E": UInt32(kVK_ANSI_E),
        "f": UInt32(kVK_ANSI_F), "F": UInt32(kVK_ANSI_F),
        "g": UInt32(kVK_ANSI_G), "G": UInt32(kVK_ANSI_G),
        "h": UInt32(kVK_ANSI_H), "H": UInt32(kVK_ANSI_H),
        "i": UInt32(kVK_ANSI_I), "I": UInt32(kVK_ANSI_I),
        "j": UInt32(kVK_ANSI_J), "J": UInt32(kVK_ANSI_J),
        "k": UInt32(kVK_ANSI_K), "K": UInt32(kVK_ANSI_K),
        "l": UInt32(kVK_ANSI_L), "L": UInt32(kVK_ANSI_L),
        "m": UInt32(kVK_ANSI_M), "M": UInt32(kVK_ANSI_M),
        "n": UInt32(kVK_ANSI_N), "N": UInt32(kVK_ANSI_N),
        "o": UInt32(kVK_ANSI_O), "O": UInt32(kVK_ANSI_O),
        "p": UInt32(kVK_ANSI_P), "P": UInt32(kVK_ANSI_P),
        "q": UInt32(kVK_ANSI_Q), "Q": UInt32(kVK_ANSI_Q),
        "r": UInt32(kVK_ANSI_R), "R": UInt32(kVK_ANSI_R),
        "s": UInt32(kVK_ANSI_S), "S": UInt32(kVK_ANSI_S),
        "t": UInt32(kVK_ANSI_T), "T": UInt32(kVK_ANSI_T),
        "u": UInt32(kVK_ANSI_U), "U": UInt32(kVK_ANSI_U),
        "v": UInt32(kVK_ANSI_V), "V": UInt32(kVK_ANSI_V),
        "w": UInt32(kVK_ANSI_W), "W": UInt32(kVK_ANSI_W),
        "x": UInt32(kVK_ANSI_X), "X": UInt32(kVK_ANSI_X),
        "y": UInt32(kVK_ANSI_Y), "Y": UInt32(kVK_ANSI_Y),
        "z": UInt32(kVK_ANSI_Z), "Z": UInt32(kVK_ANSI_Z),
        // 숫자
        "0": UInt32(kVK_ANSI_0),
        "1": UInt32(kVK_ANSI_1),
        "2": UInt32(kVK_ANSI_2),
        "3": UInt32(kVK_ANSI_3),
        "4": UInt32(kVK_ANSI_4),
        "5": UInt32(kVK_ANSI_5),
        "6": UInt32(kVK_ANSI_6),
        "7": UInt32(kVK_ANSI_7),
        "8": UInt32(kVK_ANSI_8),
        "9": UInt32(kVK_ANSI_9),
        // 특수 문자
        "-": UInt32(kVK_ANSI_Minus),
        "=": UInt32(kVK_ANSI_Equal),
        "[": UInt32(kVK_ANSI_LeftBracket),
        "]": UInt32(kVK_ANSI_RightBracket),
        "\\": UInt32(kVK_ANSI_Backslash),
        ";": UInt32(kVK_ANSI_Semicolon),
        "'": UInt32(kVK_ANSI_Quote),
        ",": UInt32(kVK_ANSI_Comma),
        ".": UInt32(kVK_ANSI_Period),
        "/": UInt32(kVK_ANSI_Slash),
        "`": UInt32(kVK_ANSI_Grave),
        " ": UInt32(kVK_Space),
    ]
}

// MARK: - Custom Button Style

struct HotkeyButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let isRecording: Bool
    let theme: AnyThemeColors

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                    .fill(isRecording ? theme.brandPrimaryMuted : theme.hoverOverlay)
            )
            .overlay(
                RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                    .stroke(isRecording ? theme.brandPrimary : Color.clear, lineWidth: AppStroke.focus)
            )
            .foregroundStyle(isRecording ? theme.textPrimary : theme.textSecondary)
            .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isRecording)
    }
}

#Preview {
    VStack(spacing: AppSpacing.large) {
        HotkeyRecorderView(for: .activateApp)
        HotkeyRecorderView(for: .translateSelection)
        HotkeyRecorderView(for: .captureScreen)
    }
    .padding()
    .frame(width: 400)
}
