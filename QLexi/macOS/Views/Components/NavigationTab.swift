//
//  NavigationTab.swift
//  QLexi
//

import Foundation

enum NavigationTab: String, CaseIterable, Hashable {
    case translate
    case history
    case vocabulary
    case settings

    nonisolated var icon: String {
        switch self {
        case .translate: return "character.bubble"
        case .history: return "clock.arrow.circlepath"
        case .vocabulary: return "character.book.closed"
        case .settings: return "gearshape"
        }
    }

    nonisolated var label: String {
        label(in: L10n.resolvedLanguage())
    }

    nonisolated func label(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .translate:
            return language.text(ko: "번역", en: "Translate")
        case .history:
            return language.text(ko: "기록", en: "History")
        case .vocabulary:
            return language.text(ko: "단어장", en: "Vocabulary")
        case .settings:
            return language.text(ko: "설정", en: "Settings")
        }
    }
}
