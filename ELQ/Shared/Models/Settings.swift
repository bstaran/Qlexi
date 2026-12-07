import Foundation

// MARK: - Direct Translation Quick Access

enum DirectTranslationDisplayMode: String, CaseIterable, Identifiable {
    case floatingHUD
    case mainWindow

    var id: String { rawValue }

    var title: String {
        title(in: L10n.resolvedLanguage())
    }

    func title(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .floatingHUD:
            return language.text(ko: "플로팅 창", en: "Floating Window")
        case .mainWindow:
            return language.text(ko: "메인 창", en: "Main Window")
        }
    }

    var description: String {
        description(in: L10n.resolvedLanguage())
    }

    func description(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .floatingHUD:
            return language.text(
                ko: "커서 근처의 작은 창에 번역 결과를 표시합니다",
                en: "Show translations in a compact window near the cursor"
            )
        case .mainWindow:
            return language.text(
                ko: "Qlexi 메인 창을 열어 번역 결과를 표시합니다",
                en: "Open Qlexi and translate in the main window"
            )
        }
    }
}

struct DirectTranslationQuickAccessSettings {
    enum Keys {
        static let displayMode = "directTranslationDisplayMode"
        static let autoDismissEnabled = "directTranslationAutoDismissEnabled"
        static let autoDismissDelay = "directTranslationAutoDismissDelay"
    }

    static let defaultDisplayMode: DirectTranslationDisplayMode = .floatingHUD
    static let defaultAutoDismissEnabled = true
    static let defaultAutoDismissDelay: TimeInterval = 10.0
    static let supportedAutoDismissDelays: [TimeInterval] = [5.0, 10.0, 30.0, 60.0]

    let displayMode: DirectTranslationDisplayMode
    let autoDismissEnabled: Bool
    let autoDismissDelay: TimeInterval

    init(userDefaults: UserDefaults = .standard) {
        if let rawMode = userDefaults.string(forKey: Keys.displayMode),
           let mode = DirectTranslationDisplayMode(rawValue: rawMode) {
            displayMode = mode
        } else {
            displayMode = Self.defaultDisplayMode
        }

        if userDefaults.object(forKey: Keys.autoDismissEnabled) == nil {
            autoDismissEnabled = Self.defaultAutoDismissEnabled
        } else {
            autoDismissEnabled = userDefaults.bool(forKey: Keys.autoDismissEnabled)
        }

        let delay = userDefaults.double(forKey: Keys.autoDismissDelay)
        if Self.supportedAutoDismissDelays.contains(delay) {
            autoDismissDelay = delay
        } else {
            autoDismissDelay = Self.defaultAutoDismissDelay
        }
    }
}
