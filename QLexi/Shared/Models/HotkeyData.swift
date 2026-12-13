import Carbon
import Foundation

/// 단축키 타입
enum HotkeyType: String, CaseIterable, Codable {
    case activateApp = "activateApp"           // Qlexi 활성화
    case translateSelection = "translateSelection" // 선택 텍스트 번역
    case captureScreen = "captureScreen"       // 화면 캡처 + OCR
    case showHistory = "showHistory"           // 히스토리 패널 토글
    case swapLanguages = "swapLanguages"       // 소스/타겟 언어 교환

    var displayName: String {
        displayName(in: L10n.resolvedLanguage())
    }

    func displayName(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .activateApp:
            return language.text(ko: "Qlexi 활성화", en: "Activate Qlexi")
        case .translateSelection:
            return language.text(ko: "선택 텍스트 번역", en: "Translate Selection")
        case .captureScreen:
            return language.text(ko: "화면 캡처 + OCR", en: "Capture Screen + OCR")
        case .showHistory:
            return language.text(ko: "기록 표시", en: "Show History")
        case .swapLanguages:
            return language.text(ko: "언어 바꾸기", en: "Swap Languages")
        }
    }

    var description: String {
        description(in: L10n.resolvedLanguage())
    }

    func description(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .activateApp:
            return language.text(
                ko: "앱을 활성화하고 번역 창을 엽니다",
                en: "Activate Qlexi and open the translation window"
            )
        case .translateSelection:
            return language.text(
                ko: "선택한 텍스트를 번역합니다",
                en: "Translate the currently selected text"
            )
        case .captureScreen:
            return language.text(
                ko: "화면을 캡처하여 OCR 번역합니다. Option을 함께 누르면 언어를 먼저 고릅니다",
                en: "Capture the screen for OCR translation. Hold Option to choose languages first"
            )
        case .showHistory:
            return language.text(
                ko: "번역 기록 패널을 전환합니다",
                en: "Toggle the translation history panel"
            )
        case .swapLanguages:
            return language.text(
                ko: "출발 언어와 도착 언어를 서로 바꿉니다",
                en: "Swap source and target languages"
            )
        }
    }

    var userDefaultsKey: String {
        "QLexiHotkey_\(rawValue)"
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
    nonisolated var hotkeyID: UInt32 {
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

    private static let keyCodeDisplayNames: [Int: String] = [
        // 알파벳
        kVK_ANSI_A: "A",
        kVK_ANSI_B: "B",
        kVK_ANSI_C: "C",
        kVK_ANSI_D: "D",
        kVK_ANSI_E: "E",
        kVK_ANSI_F: "F",
        kVK_ANSI_G: "G",
        kVK_ANSI_H: "H",
        kVK_ANSI_I: "I",
        kVK_ANSI_J: "J",
        kVK_ANSI_K: "K",
        kVK_ANSI_L: "L",
        kVK_ANSI_M: "M",
        kVK_ANSI_N: "N",
        kVK_ANSI_O: "O",
        kVK_ANSI_P: "P",
        kVK_ANSI_Q: "Q",
        kVK_ANSI_R: "R",
        kVK_ANSI_S: "S",
        kVK_ANSI_T: "T",
        kVK_ANSI_U: "U",
        kVK_ANSI_V: "V",
        kVK_ANSI_W: "W",
        kVK_ANSI_X: "X",
        kVK_ANSI_Y: "Y",
        kVK_ANSI_Z: "Z",

        // 숫자
        kVK_ANSI_0: "0",
        kVK_ANSI_1: "1",
        kVK_ANSI_2: "2",
        kVK_ANSI_3: "3",
        kVK_ANSI_4: "4",
        kVK_ANSI_5: "5",
        kVK_ANSI_6: "6",
        kVK_ANSI_7: "7",
        kVK_ANSI_8: "8",
        kVK_ANSI_9: "9",

        // 기능 키
        kVK_F1: "F1",
        kVK_F2: "F2",
        kVK_F3: "F3",
        kVK_F4: "F4",
        kVK_F5: "F5",
        kVK_F6: "F6",
        kVK_F7: "F7",
        kVK_F8: "F8",
        kVK_F9: "F9",
        kVK_F10: "F10",
        kVK_F11: "F11",
        kVK_F12: "F12",

        // 특수 키
        kVK_Space: "Space",
        kVK_Return: "↩",
        kVK_Tab: "⇥",
        kVK_Delete: "⌫",
        kVK_Escape: "⎋",
        kVK_LeftArrow: "←",
        kVK_RightArrow: "→",
        kVK_UpArrow: "↑",
        kVK_DownArrow: "↓",
        kVK_Home: "↖",
        kVK_End: "↘",
        kVK_PageUp: "⇞",
        kVK_PageDown: "⇟",

        // 기타
        kVK_ANSI_Minus: "-",
        kVK_ANSI_Equal: "=",
        kVK_ANSI_LeftBracket: "[",
        kVK_ANSI_RightBracket: "]",
        kVK_ANSI_Backslash: "\\",
        kVK_ANSI_Semicolon: ";",
        kVK_ANSI_Quote: "'",
        kVK_ANSI_Comma: ",",
        kVK_ANSI_Period: ".",
        kVK_ANSI_Slash: "/",
        kVK_ANSI_Grave: "`"
    ]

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
           let data = UserDefaults.standard.data(forKey: "QLexiGlobalHotkey"),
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

    // MARK: - OCR Language Picker Variant

    /// OCR 언어 픽커용 Option 변형. 이미 Option이 있으면 nil.
    func languagePickerVariant() -> HotkeyData? {
        let option = UInt32(optionKey)
        guard modifiers & option == 0 else { return nil }
        return HotkeyData(keyCode: keyCode, modifiers: modifiers | option)
    }

    // MARK: - Validation

    /// 유효한 단축키인지 확인 (최소 하나의 modifier 필요)
    var isValid: Bool {
        let hasModifier = (modifiers & UInt32(cmdKey)) != 0 ||
                          (modifiers & UInt32(optionKey)) != 0 ||
                          (modifiers & UInt32(controlKey)) != 0 ||
                          (modifiers & UInt32(shiftKey)) != 0
        return Self.keyCodeDisplayNames[Int(keyCode)] != nil && hasModifier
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
        Self.keyCodeDisplayNames[Int(keyCode)] ?? "?"
    }
}
