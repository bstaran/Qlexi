import Foundation
import Carbon

/// 단축키 타입
enum HotkeyType: String, CaseIterable, Codable {
    case activateApp = "activateApp"           // ELQ 활성화
    case translateSelection = "translateSelection" // 선택 텍스트 번역
    case captureScreen = "captureScreen"       // 화면 캡처 + OCR
    case showHistory = "showHistory"           // 히스토리 패널 토글
    case swapLanguages = "swapLanguages"       // 소스/타겟 언어 교환

    var displayName: String {
        switch self {
        case .activateApp: return "ELQ 활성화"
        case .translateSelection: return "선택 텍스트 번역"
        case .captureScreen: return "화면 캡처 + OCR"
        case .showHistory: return "히스토리 표시"
        case .swapLanguages: return "언어 교환"
        }
    }

    var description: String {
        switch self {
        case .activateApp: return "앱을 활성화하고 번역 창을 엽니다"
        case .translateSelection: return "선택한 텍스트를 번역합니다"
        case .captureScreen: return "화면을 캡처하여 OCR 번역합니다"
        case .showHistory: return "번역 히스토리 패널을 토글합니다"
        case .swapLanguages: return "소스와 타겟 언어를 교환합니다"
        }
    }

    var userDefaultsKey: String {
        "ELQHotkey_\(rawValue)"
    }

    var defaultHotkey: HotkeyData {
        switch self {
        case .activateApp:
            return HotkeyData(keyCode: UInt32(kVK_ANSI_E), modifiers: UInt32(cmdKey | shiftKey)) // ⌘⇧E
        case .translateSelection:
            return HotkeyData(keyCode: UInt32(kVK_ANSI_T), modifiers: UInt32(cmdKey | shiftKey)) // ⌘⇧T
        case .captureScreen:
            return HotkeyData(keyCode: UInt32(kVK_ANSI_O), modifiers: UInt32(cmdKey | shiftKey)) // ⌘⇧O
        case .showHistory:
            return HotkeyData(keyCode: UInt32(kVK_ANSI_H), modifiers: UInt32(optionKey)) // ⌥H
        case .swapLanguages:
            return HotkeyData(keyCode: UInt32(kVK_ANSI_L), modifiers: UInt32(cmdKey)) // ⌘L
        }
    }

    /// EventHotKeyID에 사용할 고유 ID
    var hotkeyID: UInt32 {
        switch self {
        case .activateApp: return 1
        case .translateSelection: return 2
        case .captureScreen: return 3
        case .showHistory: return 4
        case .swapLanguages: return 5
        }
    }
}

/// 글로벌 단축키 데이터 모델
struct HotkeyData: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: UInt32

    // MARK: - Legacy Support (기존 단일 단축키 호환)

    /// 기본 단축키: ⌘⇧E (레거시 호환용)
    static let defaultHotkey = HotkeyData(
        keyCode: UInt32(kVK_ANSI_E),
        modifiers: UInt32(cmdKey | shiftKey)
    )

    // MARK: - Persistence

    /// 특정 타입의 단축키 로드
    static func load(for type: HotkeyType) -> HotkeyData {
        // 먼저 새 키로 로드 시도
        if let data = UserDefaults.standard.data(forKey: type.userDefaultsKey),
           let hotkey = try? JSONDecoder().decode(HotkeyData.self, from: data) {
            return hotkey
        }

        // activateApp의 경우 레거시 키 확인
        if type == .activateApp,
           let data = UserDefaults.standard.data(forKey: "ELQGlobalHotkey"),
           let hotkey = try? JSONDecoder().decode(HotkeyData.self, from: data) {
            // 새 키로 마이그레이션
            hotkey.save(for: type)
            return hotkey
        }

        return type.defaultHotkey
    }

    /// 특정 타입으로 단축키 저장
    func save(for type: HotkeyType) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: type.userDefaultsKey)
    }

    /// 특정 타입의 단축키 리셋
    static func reset(for type: HotkeyType) {
        UserDefaults.standard.removeObject(forKey: type.userDefaultsKey)
    }

    // MARK: - Validation

    /// 유효한 단축키인지 확인 (최소 하나의 modifier 필요)
    var isValid: Bool {
        let hasModifier = (modifiers & UInt32(cmdKey)) != 0 ||
                          (modifiers & UInt32(optionKey)) != 0 ||
                          (modifiers & UInt32(controlKey)) != 0 ||
                          (modifiers & UInt32(shiftKey)) != 0
        return keyCode != 0 && hasModifier
    }

    // MARK: - Display String

    /// 사용자에게 표시할 단축키 문자열 (예: "⌘⇧E")
    var displayString: String {
        var result = ""

        // Modifier 순서: Control, Option, Shift, Command
        if (modifiers & UInt32(controlKey)) != 0 {
            result += "⌃"
        }
        if (modifiers & UInt32(optionKey)) != 0 {
            result += "⌥"
        }
        if (modifiers & UInt32(shiftKey)) != 0 {
            result += "⇧"
        }
        if (modifiers & UInt32(cmdKey)) != 0 {
            result += "⌘"
        }

        result += keyCodeToString(keyCode)
        return result
    }

    /// keyCode를 문자열로 변환
    private func keyCodeToString(_ keyCode: UInt32) -> String {
        switch Int(keyCode) {
        // 알파벳
        case kVK_ANSI_A: return "A"
        case kVK_ANSI_B: return "B"
        case kVK_ANSI_C: return "C"
        case kVK_ANSI_D: return "D"
        case kVK_ANSI_E: return "E"
        case kVK_ANSI_F: return "F"
        case kVK_ANSI_G: return "G"
        case kVK_ANSI_H: return "H"
        case kVK_ANSI_I: return "I"
        case kVK_ANSI_J: return "J"
        case kVK_ANSI_K: return "K"
        case kVK_ANSI_L: return "L"
        case kVK_ANSI_M: return "M"
        case kVK_ANSI_N: return "N"
        case kVK_ANSI_O: return "O"
        case kVK_ANSI_P: return "P"
        case kVK_ANSI_Q: return "Q"
        case kVK_ANSI_R: return "R"
        case kVK_ANSI_S: return "S"
        case kVK_ANSI_T: return "T"
        case kVK_ANSI_U: return "U"
        case kVK_ANSI_V: return "V"
        case kVK_ANSI_W: return "W"
        case kVK_ANSI_X: return "X"
        case kVK_ANSI_Y: return "Y"
        case kVK_ANSI_Z: return "Z"
        // 숫자
        case kVK_ANSI_0: return "0"
        case kVK_ANSI_1: return "1"
        case kVK_ANSI_2: return "2"
        case kVK_ANSI_3: return "3"
        case kVK_ANSI_4: return "4"
        case kVK_ANSI_5: return "5"
        case kVK_ANSI_6: return "6"
        case kVK_ANSI_7: return "7"
        case kVK_ANSI_8: return "8"
        case kVK_ANSI_9: return "9"
        // 기능 키
        case kVK_F1: return "F1"
        case kVK_F2: return "F2"
        case kVK_F3: return "F3"
        case kVK_F4: return "F4"
        case kVK_F5: return "F5"
        case kVK_F6: return "F6"
        case kVK_F7: return "F7"
        case kVK_F8: return "F8"
        case kVK_F9: return "F9"
        case kVK_F10: return "F10"
        case kVK_F11: return "F11"
        case kVK_F12: return "F12"
        // 특수 키
        case kVK_Space: return "Space"
        case kVK_Return: return "↩"
        case kVK_Tab: return "⇥"
        case kVK_Delete: return "⌫"
        case kVK_Escape: return "⎋"
        case kVK_LeftArrow: return "←"
        case kVK_RightArrow: return "→"
        case kVK_UpArrow: return "↑"
        case kVK_DownArrow: return "↓"
        case kVK_Home: return "↖"
        case kVK_End: return "↘"
        case kVK_PageUp: return "⇞"
        case kVK_PageDown: return "⇟"
        // 기타
        case kVK_ANSI_Minus: return "-"
        case kVK_ANSI_Equal: return "="
        case kVK_ANSI_LeftBracket: return "["
        case kVK_ANSI_RightBracket: return "]"
        case kVK_ANSI_Backslash: return "\\"
        case kVK_ANSI_Semicolon: return ";"
        case kVK_ANSI_Quote: return "'"
        case kVK_ANSI_Comma: return ","
        case kVK_ANSI_Period: return "."
        case kVK_ANSI_Slash: return "/"
        case kVK_ANSI_Grave: return "`"
        default: return "?"
        }
    }
}
