//
//  HUDPresentationSession.swift
//  QLexi
//

import Foundation

/// Direct Translation HUD의 show/dismiss/pin/auto-dismiss 규칙을 한 module에 모은다.
@MainActor
struct HUDPresentationSession {
    private(set) var presentation = DirectTranslationPresentationState()
    private(set) var pin = DirectTranslationPinState()
    private(set) var dismissPolicy: DirectTranslationDismissPolicy?

    mutating func begin(policy: DirectTranslationDismissPolicy) -> Int {
        pin.reset()
        dismissPolicy = policy
        return presentation.begin()
    }

    mutating func end() {
        presentation.end()
        pin.reset()
        dismissPolicy = nil
    }

    func isActive(_ presentationID: Int) -> Bool {
        presentation.isActive(presentationID)
    }

    var allowsContextDismissal: Bool {
        pin.allowsContextDismissal
    }

    var isMovableByWindowBackground: Bool {
        pin.isMovableByWindowBackground
    }

    var preservesPanelPosition: Bool {
        pin.preservesPanelPosition
    }

    mutating func setPinned(_ isPinned: Bool) {
        pin.setPinned(isPinned)
    }

    /// auto-dismiss 타이머를 걸어야 하면 delay를 반환한다. 아니면 nil.
    func autoDismissDelayIfNeeded() -> TimeInterval? {
        guard allowsContextDismissal else { return nil }
        guard let settings = dismissPolicy?.autoDismissSettings else { return nil }
        guard settings.autoDismissEnabled else { return nil }
        return settings.autoDismissDelay
    }

    /// 타이머가 울렸을 때 dismiss할지, 번역/단어 뜻 조회 중이면 재예약할지.
    enum AutoDismissTickDecision: Equatable {
        case dismiss
        case reschedule
        case ignore
    }

    func decideAutoDismissTick(
        presentationID: Int,
        isTranslationInProgress: Bool,
        isWordPanelActive: Bool = false
    ) -> AutoDismissTickDecision {
        guard isActive(presentationID), allowsContextDismissal else { return .ignore }
        if isTranslationInProgress || isWordPanelActive {
            return .reschedule
        }
        return .dismiss
    }
}
