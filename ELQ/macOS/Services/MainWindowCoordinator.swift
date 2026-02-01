import Foundation
import SwiftUI

@Observable
final class MainWindowCoordinator {
    enum PendingAction: Equatable {
        case translate(text: String)
    }

    var pendingAction: PendingAction?
    var trafficLightEndX: CGFloat = 70
    var trafficLightMidY: CGFloat = 0

    func requestTranslate(text: String) {
        pendingAction = .translate(text: text)
    }

    func consumePendingAction() -> PendingAction? {
        let action = pendingAction
        pendingAction = nil
        return action
    }
}
