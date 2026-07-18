//
//  ClipboardTranslationTrigger.swift
//  ELQ
//

import Foundation

/// 더블카피 감지 → 번역할 텍스트. AppDelegate는 이 seam만 구독한다.
@MainActor
final class ClipboardTranslationTrigger {
    static let shared = ClipboardTranslationTrigger()

    var onTriggered: ((String) -> Void)?
    private(set) var isEnabled = false

    private let monitor: ClipboardMonitorService

    init(monitor: ClipboardMonitorService = .shared) {
        self.monitor = monitor
    }

    func setEnabled(_ enabled: Bool) {
        guard isEnabled != enabled else { return }
        isEnabled = enabled

        if enabled {
            monitor.onClipboardChange = { [weak self] text in
                self?.onTriggered?(text)
            }
            monitor.startMonitoring()
        } else {
            monitor.stopMonitoring()
            monitor.onClipboardChange = nil
        }
    }
}
