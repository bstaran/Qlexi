import Foundation
import SwiftUI

@Observable
final class MainWindowCoordinator {
    enum PendingAction: Equatable {
        case translate(text: String)
        case switchTab(NavigationTab)
    }

    var pendingAction: PendingAction?
    var trafficLightEndX: CGFloat = 70
    var trafficLightMidY: CGFloat = 0

    func requestTranslate(text: String) {
        pendingAction = .translate(text: text)
    }

    func requestSwitchTab(_ tab: NavigationTab) {
        pendingAction = .switchTab(tab)
    }

    func consumePendingAction() -> PendingAction? {
        let action = pendingAction
        pendingAction = nil
        return action
    }
}
