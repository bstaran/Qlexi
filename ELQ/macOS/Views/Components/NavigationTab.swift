//
//  NavigationTab.swift
//  ELQ
//

import Foundation

enum NavigationTab: String, CaseIterable {
    case translate
    case history
    case vocabulary
    case settings

    var icon: String {
        switch self {
        case .translate: return "character.bubble"
        case .history: return "clock.arrow.circlepath"
        case .vocabulary: return "character.book.closed"
        case .settings: return "gearshape"
        }
    }

    var label: String {
        switch self {
        case .translate: return "Translate"
        case .history: return "History"
        case .vocabulary: return "Vocabulary"
        case .settings: return "Settings"
        }
    }
}
